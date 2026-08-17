class_name HitscanWeapon
extends Node3D

const CRITICAL_IMPACT_EFFECT := preload("res://scripts/effects/critical_impact_effect.gd")


signal fired(recoil_impulse: float, shot_direction: Vector3)
signal profile_changed(new_profile: WeaponProfile)


@export var profile: WeaponProfile
@export var player_control: bool = true
@export var tank_body_path: NodePath
@export var muzzle_point_path: NodePath
@export var muzzle_flash_path: NodePath
@export var shot_audio_path: NodePath

var cooldown_remaining: float = 0.0
var shots_fired: int = 0
var last_hit_name: String = "none"
var _barrel_side: float = -1.0
var _firebird_stream: FirebirdStream
var _charging: bool = false
var _charge_remaining: float = 0.0
var magazine_rounds: int = 0
var magazine_reload_remaining: float = 0.0
var _magazine_recharge_progress: float = 0.0
var _railgun_charge_effect: RailgunChargeEffect
var external_trigger_held: bool = false
var _external_trigger_previous: bool = false
var _continuous_active: bool = false
var last_was_critical: bool = false

@onready var tank_body: RigidBody3D = get_node_or_null(tank_body_path) as RigidBody3D
@onready var muzzle_point: Marker3D = get_node_or_null(muzzle_point_path) as Marker3D
@onready var muzzle_flash: MuzzleFlash = get_node_or_null(muzzle_flash_path) as MuzzleFlash
@onready var shot_audio: AudioStreamPlayer3D = get_node_or_null(shot_audio_path) as AudioStreamPlayer3D


func _ready() -> void:
	if profile == null:
		push_error("HitscanWeapon requires a WeaponProfile resource.")
		return

	if _firebird_stream != null:
		_firebird_stream.emitting = false
	_continuous_active = false
	_external_trigger_previous = false
	if shot_audio != null:
		shot_audio.stop()

	if muzzle_flash != null:
		muzzle_flash.visible = false
		muzzle_flash.texture = null
		if ResourceLoader.exists(profile.muzzle_flash_texture_path):
			muzzle_flash.texture = load(profile.muzzle_flash_texture_path) as Texture2D
			muzzle_flash.pixel_size = profile.muzzle_pixel_size
			muzzle_flash.tint = profile.muzzle_tint

	if shot_audio != null and ResourceLoader.exists(profile.shot_sound_path):
		shot_audio.stream = load(profile.shot_sound_path) as AudioStream
		shot_audio.volume_db = profile.shot_volume_db
		shot_audio.max_distance = profile.audible_distance_m
		var stream := shot_audio.stream.duplicate()
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = profile.continuous_fire
		elif stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = (
				AudioStreamWAV.LOOP_FORWARD
				if profile.continuous_fire
				else AudioStreamWAV.LOOP_DISABLED
			)
		shot_audio.stream = stream

	if profile.continuous_fire:
		_setup_firebird_stream()
	magazine_rounds = profile.magazine_capacity
	magazine_reload_remaining = 0.0
	_magazine_recharge_progress = 0.0
	profile_changed.emit(profile)


func _physics_process(delta: float) -> void:
	cooldown_remaining = maxf(cooldown_remaining - delta, 0.0)
	if tank_body is TankController and not (tank_body as TankController).can_fire_weapon():
		_charging = false
		_charge_remaining = 0.0
		_cancel_charge_effect()
		_set_continuous_fire_active(false)
		external_trigger_held = false
		_external_trigger_previous = false
		return
	if _charging:
		_charge_remaining = maxf(_charge_remaining - delta, 0.0)
		if is_zero_approx(_charge_remaining):
			_charging = false
			fire(false)
	if profile == null:
		return
	var trigger_held := (
		Input.is_action_pressed(&"fire") if player_control else external_trigger_held
	)
	var trigger_just_pressed := (
		Input.is_action_just_pressed(&"fire")
		if player_control
		else trigger_held and not _external_trigger_previous
	)
	if profile.continuous_fire:
		_recharge_continuous_magazine(delta, trigger_held)
	elif magazine_reload_remaining > 0.0:
		magazine_reload_remaining = maxf(magazine_reload_remaining - delta, 0.0)
		if is_zero_approx(magazine_reload_remaining):
			magazine_rounds = profile.magazine_capacity
	if profile.continuous_fire:
		var can_emit := (
			trigger_held
			and magazine_reload_remaining <= 0.0
			and (profile.magazine_capacity == 0 or magazine_rounds > 0)
		)
		_set_continuous_fire_active(can_emit)
	if profile.requires_charge:
		if trigger_just_pressed and cooldown_remaining <= 0.0 and not _charging:
			_start_charge()
	elif trigger_held and cooldown_remaining <= 0.0:
		fire()
	_external_trigger_previous = trigger_held


func fire(play_audio: bool = true) -> void:
	if profile == null or tank_body == null or muzzle_point == null:
		return
	if tank_body is TankController and not (tank_body as TankController).can_fire_weapon():
		return
	if profile.magazine_capacity > 0:
		if magazine_reload_remaining > 0.0 or magazine_rounds <= 0:
			return
		magazine_rounds -= 1
		if magazine_rounds <= 0 and not profile.continuous_fire:
			magazine_reload_remaining = profile.magazine_reload_time

	cooldown_remaining = profile.reload_time
	shots_fired += 1
	var direction := -muzzle_point.global_basis.z.normalized()
	direction = _resolve_auto_aim(direction)
	if profile.spread_degrees > 0.0 and not profile.continuous_fire:
		var half_angle := deg_to_rad(profile.spread_degrees * 0.5)
		var local_direction := Vector3(
			tan(randf_range(-half_angle, half_angle)),
			tan(randf_range(-half_angle, half_angle)),
			-1.0
		).normalized()
		direction = (muzzle_point.global_basis * local_direction).normalized()
	var ray_start := muzzle_point.global_position + direction * 0.12
	ray_start += muzzle_point.global_basis.x * profile.muzzle_lateral_correction_m
	var ray_end := ray_start + direction * profile.range_m
	if profile.alternate_barrels:
		_barrel_side *= -1.0
		ray_start += (
			muzzle_point.global_basis.x * _barrel_side * profile.barrel_offset_m
		)
	var muzzle_obstruction := _find_muzzle_obstruction(ray_start, direction)

	if muzzle_flash != null and not profile.continuous_fire and muzzle_obstruction.is_empty():
		muzzle_flash.play_flash()
	if not profile.continuous_fire and play_audio:
		_play_one_shot_audio()

	# The weapon kick remains readable, but only a small part of the profile
	# impulse moves the whole hull. The slower suspension animation carries the
	# rest of the recoil visually.
	var recoil := (
		-direction * profile.recoil_impulse * profile.body_recoil_multiplier
	)
	var recoil_offset := muzzle_point.global_position - tank_body.global_position
	if tank_body is TankController:
		(tank_body as TankController).apply_weapon_recoil(
			recoil, recoil_offset, profile.recoil_angular_multiplier
		)
	else:
		tank_body.apply_impulse(recoil, recoil_offset)
	if profile.recoil_angular_multiplier > 1.0 and not tank_body is TankController:
		tank_body.apply_torque_impulse(
			recoil_offset.cross(recoil)
			* (profile.recoil_angular_multiplier - 1.0)
		)
	fired.emit(profile.recoil_impulse, direction)
	if not muzzle_obstruction.is_empty():
		var blocked_position: Vector3 = muzzle_obstruction["position"]
		var blocked_normal: Vector3 = muzzle_obstruction["normal"]
		var blocked_collider := muzzle_obstruction["collider"] as CollisionObject3D
		last_hit_name = blocked_collider.name if blocked_collider != null else "barrel obstruction"
		_spawn_impact(blocked_position, blocked_normal)
		_spawn_impact_audio(blocked_position)
		_apply_splash_damage(blocked_position, null)
		return
	if profile.continuous_fire:
		_fire_firebird_cone(ray_start, direction)
		return
	if profile.shot_kind == WeaponProfile.ShotKind.PROJECTILE:
		_spawn_projectile(ray_start, direction)
		return
	if profile.pierces_tanks:
		_fire_piercing_hitscan(ray_start, ray_end, direction)
		return

	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = _get_shot_exclusions()
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		last_hit_name = "none"
		_spawn_beam(ray_start, ray_end)
		return

	var hit_position: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
	_spawn_beam(ray_start, hit_position)
	var collider := hit["collider"] as CollisionObject3D
	var hit_body := _resolve_tank_body(collider)
	last_hit_name = hit_body.name if hit_body != null else (collider.name if collider != null else "unknown")

	if hit_body != null:
		hit_body.apply_weapon_impact(
			direction * profile.impact_impulse,
			hit_position - hit_body.global_position
		)
	elif collider is RigidBody3D:
		(collider as RigidBody3D).apply_impulse(
			direction * profile.impact_impulse,
			hit_position - (collider as RigidBody3D).global_position
		)

	var critical_impact := false
	if collider != null and collider.has_method("apply_damage"):
		var shot_damage := _roll_damage()
		critical_impact = last_was_critical
		collider.call("apply_damage", shot_damage, tank_body)
		_apply_secondary_damage(hit_body)
	_apply_splash_damage(hit_position, hit_body)

	_spawn_impact(hit_position, hit_normal, critical_impact)
	_spawn_impact_audio(hit_position)


func _fire_firebird_cone(ray_start: Vector3, direction: Vector3) -> void:
	var struck_names: Array[String] = []
	var half_cone := deg_to_rad(profile.spread_degrees * 0.5)
	var owner := tank_body as TankController
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var candidate := node as TankController
		if (
			candidate == null
			or candidate == owner
			or not candidate.is_alive
			or candidate.spawn_protection_remaining > 0.0
			or (owner != null and candidate.team_id == owner.team_id)
		):
			continue
		var aim_point := candidate.get_aim_point()
		var offset := aim_point - ray_start
		var distance := offset.length()
		if distance <= 0.05 or distance > profile.range_m:
			continue
		var candidate_direction := offset / distance
		if direction.angle_to(candidate_direction) > half_cone:
			continue
		if not _firebird_has_line_of_sight(candidate, ray_start, aim_point):
			continue
		candidate.apply_weapon_impact(
			direction * profile.impact_impulse,
			aim_point - candidate.global_position
		)
		candidate.apply_damage(_roll_damage(), owner)
		_apply_secondary_damage(candidate)
		struck_names.append(candidate.combat_name)
	last_hit_name = ", ".join(struck_names) if not struck_names.is_empty() else "none"


func _firebird_has_line_of_sight(
	candidate: TankController,
	start: Vector3,
	finish: Vector3
) -> bool:
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.exclude = _get_shot_exclusions()
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return _resolve_tank_body(hit["collider"] as CollisionObject3D) == candidate


func _fire_piercing_hitscan(
	ray_start: Vector3,
	ray_end: Vector3,
	direction: Vector3
) -> void:
	var exclusions := _get_shot_exclusions()
	var trace_start := ray_start
	var beam_finish := ray_end
	var struck_tanks: Dictionary = {}
	var hit_names: Array[String] = []

	# Railgun may cross several tank hitboxes, but the first non-tank collider
	# (wall, floor or prop) terminates both damage and the visible beam.
	for _pass in 12:
		var query := PhysicsRayQueryParameters3D.create(trace_start, ray_end)
		query.exclude = exclusions
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			break

		var hit_position: Vector3 = hit["position"]
		var hit_normal: Vector3 = hit["normal"]
		var collider := hit["collider"] as CollisionObject3D
		var hit_body := _resolve_tank_body(collider)
		if hit_body == null:
			beam_finish = hit_position
			if collider is RigidBody3D:
				(collider as RigidBody3D).apply_impulse(
					direction * profile.impact_impulse,
					hit_position - (collider as RigidBody3D).global_position
				)
			var critical_impact := false
			if collider != null and collider.has_method("apply_damage"):
				var shot_damage := _roll_damage()
				critical_impact = last_was_critical
				collider.call("apply_damage", shot_damage, tank_body)
			_spawn_impact(hit_position, hit_normal, critical_impact)
			_spawn_impact_audio(hit_position)
			break

		var tank_id := hit_body.get_instance_id()
		if not struck_tanks.has(tank_id):
			struck_tanks[tank_id] = true
			hit_names.append(hit_body.name)
			hit_body.apply_weapon_impact(
				direction * profile.impact_impulse,
				hit_position - hit_body.global_position
			)
			var shot_damage := _roll_damage()
			var critical_impact := last_was_critical
			if collider != null and collider.has_method("apply_damage"):
				collider.call(
					"apply_damage",
					shot_damage,
					tank_body
				)
			else:
				hit_body.apply_damage(
					shot_damage,
					tank_body as TankController
				)
			_apply_secondary_damage(hit_body)
			_spawn_impact(hit_position, hit_normal, critical_impact)
			_spawn_impact_audio(hit_position)

		# Ignore every collider belonging to this tank before tracing onward, so
		# hull and turret hitboxes cannot consume the same shot twice.
		exclusions.append(hit_body.get_rid())
		if collider != null:
			exclusions.append(collider.get_rid())
		for node: Node in hit_body.find_children("*", "Area3D", true, false):
			var area := node as Area3D
			if area != null:
				exclusions.append(area.get_rid())
		trace_start = hit_position + direction * 0.08

	last_hit_name = ", ".join(hit_names) if not hit_names.is_empty() else "none"
	_spawn_beam(ray_start, beam_finish)


func _spawn_projectile(position: Vector3, direction: Vector3) -> void:
	var projectile := PlasmaProjectile.new()
	_get_effect_parent().add_child(projectile)
	projectile.global_position = position
	projectile.configure(
		direction,
		profile.projectile_speed,
		profile.range_m,
		profile.impact_impulse,
		profile.damage * _get_damage_multiplier(),
		tank_body,
		profile.projectile_radius,
		_load_texture(profile.projectile_texture_path),
		_load_texture(profile.projectile_launch_texture_path),
		profile.projectile_frames,
		profile.projectile_fps,
		profile.projectile_start_tint,
		profile.projectile_end_tint,
		profile.projectile_color_hold_duration,
		profile.projectile_launch_duration,
		_load_texture(profile.impact_texture_path),
		profile.impact_frames,
		profile.impact_fps,
		profile.impact_pixel_size
	)


func _spawn_impact(position: Vector3, normal: Vector3, critical: bool = false) -> void:
	if not ResourceLoader.exists(profile.impact_texture_path):
		return
	var effect := ImpactFlipbook.new()
	effect.configure(
		load(profile.impact_texture_path) as Texture2D,
		profile.impact_frames,
		profile.impact_fps,
		profile.impact_pixel_size,
		profile.impact_tint
	)
	_get_effect_parent().add_child(effect)
	effect.global_position = position + normal * 0.06
	if critical:
		var electricity := CRITICAL_IMPACT_EFFECT.new()
		_get_effect_parent().add_child(electricity)
		electricity.global_position = position + normal * 0.14
		electricity.configure()


func _spawn_impact_audio(position: Vector3) -> void:
	if not ResourceLoader.exists(profile.impact_sound_path):
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = load(profile.impact_sound_path) as AudioStream
	player.volume_db = profile.shot_volume_db - 2.0
	player.bus = &"SFX"
	player.max_distance = profile.audible_distance_m
	player.finished.connect(player.queue_free)
	_get_effect_parent().add_child(player)
	player.global_position = position
	player.play()


func _get_effect_parent() -> Node:
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return get_tree().root


func set_profile(new_profile: WeaponProfile) -> void:
	_cancel_charge_effect()
	_charging = false
	_charge_remaining = 0.0
	profile = new_profile
	cooldown_remaining = 0.0
	_ready()


func _start_charge() -> void:
	_charging = true
	_charge_remaining = profile.charge_time
	_spawn_charge_effect()
	_play_one_shot_audio()


func _spawn_beam(start: Vector3, finish: Vector3) -> void:
	if profile.beam_texture_path.is_empty():
		return
	var texture := _load_texture(profile.beam_texture_path)
	if texture == null:
		return
	var beam := RailgunBeam.new()
	_get_effect_parent().add_child(beam)
	beam.configure(
		start,
		finish,
		texture,
		profile.beam_pixel_size,
		profile.beam_tint,
		profile.beam_duration,
		profile.beam_spread_multiplier
	)


func get_reload_progress() -> float:
	if profile == null or profile.reload_time <= 0.0:
		return 1.0
	if profile.magazine_capacity > 0:
		if profile.continuous_fire:
			return clampf(
				float(magazine_rounds) / float(profile.magazine_capacity), 0.0, 1.0
			)
		if magazine_reload_remaining > 0.0:
			return 1.0 - clampf(
				magazine_reload_remaining / profile.magazine_reload_time, 0.0, 1.0
			)
		return clampf(
			float(magazine_rounds) / float(profile.magazine_capacity), 0.0, 1.0
		)
	return 1.0 - clampf(cooldown_remaining / profile.reload_time, 0.0, 1.0)


func _play_one_shot_audio() -> void:
	if shot_audio == null or shot_audio.stream == null:
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = shot_audio.stream
	voice.volume_db = profile.shot_volume_db
	voice.bus = &"SFX"
	voice.max_distance = profile.audible_distance_m
	voice.unit_size = shot_audio.unit_size
	voice.finished.connect(voice.queue_free)
	add_child(voice)
	voice.play()


func _set_continuous_fire_active(active: bool) -> void:
	var was_active := _continuous_active
	_continuous_active = active
	var can_emit := active
	if can_emit and muzzle_point != null:
		var direction := -muzzle_point.global_basis.z.normalized()
		can_emit = _find_muzzle_obstruction(
			muzzle_point.global_position + direction * 0.12,
			direction
		).is_empty()
	if _firebird_stream != null:
		_firebird_stream.emitting = can_emit
	if muzzle_flash != null:
		# Firebird illuminates the emitted flame volume, not a white muzzle ribbon.
		muzzle_flash.set_continuous_glow(false)
	if shot_audio == null or shot_audio.stream == null:
		return
	if active and not shot_audio.playing:
		shot_audio.play()
	elif not active and shot_audio.playing:
		shot_audio.stop()


func _recharge_continuous_magazine(delta: float, trigger_held: bool) -> void:
	if trigger_held or profile.magazine_capacity <= 0:
		_magazine_recharge_progress = 0.0
		return
	if magazine_rounds >= profile.magazine_capacity:
		magazine_rounds = profile.magazine_capacity
		_magazine_recharge_progress = 0.0
		return
	var rounds_per_second := (
		float(profile.magazine_capacity) / maxf(profile.magazine_reload_time, 0.1)
	)
	_magazine_recharge_progress += delta * rounds_per_second
	var recovered := floori(_magazine_recharge_progress)
	if recovered <= 0:
		return
	magazine_rounds = mini(magazine_rounds + recovered, profile.magazine_capacity)
	_magazine_recharge_progress -= float(recovered)


func _setup_firebird_stream() -> void:
	if _firebird_stream == null:
		_firebird_stream = FirebirdStream.new()
		_firebird_stream.name = "FirebirdStream"
		muzzle_point.add_child(_firebird_stream)
	_firebird_stream.texture = _load_texture(profile.muzzle_flash_texture_path)
	_firebird_stream.frame_count = profile.flame_frames
	_firebird_stream.frames_per_second = profile.flame_fps
	_firebird_stream.particle_pixel_size = profile.flame_pixel_size
	_firebird_stream.particle_speed = profile.flame_speed
	_firebird_stream.particle_lifetime = profile.flame_lifetime
	_firebird_stream.particles_per_second = profile.flame_particles_per_second
	_firebird_stream.spread_degrees = profile.spread_degrees
	_firebird_stream.prepare_pool()


func _spawn_charge_effect() -> void:
	_cancel_charge_effect()
	var direction := -muzzle_point.global_basis.z.normalized()
	if not _find_muzzle_obstruction(
		muzzle_point.global_position + direction * 0.12,
		direction
	).is_empty():
		return
	var textures: Array[Texture2D] = [
		_load_texture(profile.charge_part1_texture_path),
		_load_texture(profile.charge_part2_texture_path),
		_load_texture(profile.charge_part3_texture_path),
	]
	if textures[0] == null or textures[1] == null or textures[2] == null:
		return
	_railgun_charge_effect = RailgunChargeEffect.new()
	muzzle_point.add_child(_railgun_charge_effect)
	# The authored marker sits on the metal cap. Move the complete charge effect
	# beyond it so no frame, ring or light overlaps the turret body.
	_railgun_charge_effect.position = Vector3(0.0, 0.0, -0.42)
	_railgun_charge_effect.configure(
		textures,
		profile.charge_time,
		profile.beam_tint,
		profile.charge_light_energy,
		profile.charge_light_range
	)


func _cancel_charge_effect() -> void:
	if is_instance_valid(_railgun_charge_effect):
		_railgun_charge_effect.queue_free()
	_railgun_charge_effect = null


func _load_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func set_external_trigger(active: bool) -> void:
	external_trigger_held = active


func _get_damage_multiplier() -> float:
	if tank_body != null and tank_body.has_method("get_damage_multiplier"):
		return float(tank_body.call("get_damage_multiplier"))
	return tank_body.damage_multiplier if tank_body is TankController else 1.0


func _roll_damage() -> float:
	last_was_critical = profile.critical_chance > 0.0 and randf() < profile.critical_chance
	var multiplier := profile.critical_damage_multiplier if last_was_critical else 1.0
	return profile.damage * multiplier * _get_damage_multiplier()


func _apply_secondary_damage(hit_body: TankController) -> void:
	if (
		hit_body == null
		or profile.burning_damage_per_second <= 0.0
		or profile.burning_duration <= 0.0
	):
		return
	hit_body.apply_burning(
		profile.burning_damage_per_second * _get_damage_multiplier(),
		profile.burning_duration,
		tank_body as TankController
	)


func _apply_splash_damage(impact_position: Vector3, direct_hit: TankController) -> void:
	if profile.splash_radius_m <= 0.0 or profile.splash_damage_multiplier <= 0.0:
		return
	var owner := tank_body as TankController
	# Thunder opts into close-range self-damage through its profile. Other
	# weapons keep the legacy zero-self-damage behaviour.
	if owner != null and profile.splash_self_damage_multiplier > 0.0:
		var owner_point := owner.get_aim_point()
		var owner_distance := impact_position.distance_to(owner_point)
		if owner_distance <= profile.splash_radius_m:
			var owner_falloff := lerpf(
				1.0, 0.30, owner_distance / maxf(profile.splash_radius_m, 0.01)
			)
			owner.apply_damage(
				profile.damage
					* profile.splash_self_damage_multiplier
					* owner_falloff,
				owner
			)
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var candidate := node as TankController
		if (
			candidate == null
			or candidate == direct_hit
			or candidate == owner
			or not candidate.is_alive
			or candidate.spawn_protection_remaining > 0.0
			or (owner != null and candidate.team_id == owner.team_id)
		):
			continue
		var aim_point := candidate.get_aim_point()
		var distance := impact_position.distance_to(aim_point)
		if distance > profile.splash_radius_m:
			continue
		var query := PhysicsRayQueryParameters3D.create(
			impact_position + Vector3.UP * 0.12,
			aim_point,
			5
		)
		query.exclude = _get_shot_exclusions()
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
		if not obstruction.is_empty():
			var obstruction_body := _resolve_tank_body(
				obstruction["collider"] as CollisionObject3D
			)
			if obstruction_body != candidate:
				continue
		var falloff := lerpf(1.0, 0.38, distance / profile.splash_radius_m)
		candidate.apply_damage(
			profile.damage * profile.splash_damage_multiplier * falloff * _get_damage_multiplier(),
			owner
		)
		var radial := candidate.global_position - impact_position
		radial.y = maxf(radial.y, 0.16)
		if radial.length_squared() > 0.01:
			candidate.apply_weapon_impact(
				radial.normalized()
				* profile.impact_impulse
				* profile.splash_impulse_multiplier
				* falloff,
				aim_point - candidate.global_position
			)


func _resolve_tank_body(collider: CollisionObject3D) -> TankController:
	if collider is TankController:
		return collider as TankController
	if collider != null and collider.has_method("get_tank_body"):
		return collider.call("get_tank_body") as TankController
	return null


func _resolve_auto_aim(base_direction: Vector3) -> Vector3:
	if not profile.auto_aim_enabled or tank_body == null or muzzle_point == null:
		return base_direction
	var best_direction := base_direction
	var best_score := INF
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var candidate := node as TankController
		if candidate == null or candidate == tank_body or not candidate.is_alive:
			continue
		if tank_body is TankController and candidate.team_id == (tank_body as TankController).team_id:
			continue
		# Sample both turret and hull. A single point at the turret centre could be
		# hidden by a low wall even when most of the target was clearly exposed.
		var aim_points: Array[Vector3] = [
			candidate.get_turret_aim_point(),
			candidate.get_aim_point(),
			candidate.global_position
				+ candidate.global_basis.y.normalized()
				* candidate.handling.aim_target_height * 0.58,
		]
		for aim_point: Vector3 in aim_points:
			var offset := aim_point - muzzle_point.global_position
			if offset.length() > profile.range_m or offset.length_squared() < 0.01:
				continue
			var local := muzzle_point.global_basis.inverse() * offset.normalized()
			var horizontal_angle := absf(rad_to_deg(atan2(local.x, -local.z)))
			var horizontal_length := maxf(Vector2(local.x, local.z).length(), 0.001)
			var vertical_angle := absf(rad_to_deg(atan2(local.y, horizontal_length)))
			# Horizontal assistance must never steer the turret for the player. Keep
			# a narrow left/right cone, but retain the generous vertical correction
			# needed to catch tall Mammoth hulls, ramps and airborne targets.
			if (
				horizontal_angle > profile.auto_aim_horizontal_degrees * 0.62
				or vertical_angle > profile.auto_aim_vertical_degrees * 1.08
			):
				continue
			if not _has_auto_aim_line_of_sight(candidate, aim_point):
				continue
			var score := horizontal_angle * 2.15 + vertical_angle * 0.34 + offset.length() * 0.001
			if score < best_score:
				best_score = score
				var assisted_local := Vector3(
					local.x * 0.28,
					local.y * 0.86,
					-absf(local.z)
				).normalized()
				best_direction = (muzzle_point.global_basis * assisted_local).normalized()
	return best_direction


func _has_auto_aim_line_of_sight(candidate: TankController, aim_point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(muzzle_point.global_position, aim_point)
	query.exclude = _get_shot_exclusions()
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return _resolve_tank_body(hit["collider"] as CollisionObject3D) == candidate


func _get_shot_exclusions() -> Array[RID]:
	var exclusions: Array[RID] = []
	if tank_body == null:
		return exclusions
	exclusions.append(tank_body.get_rid())
	for node: Node in tank_body.find_children("*", "Area3D", true, false):
		var area := node as Area3D
		if area != null:
			exclusions.append(area.get_rid())
	return exclusions


func _find_muzzle_obstruction(ray_start: Vector3, direction: Vector3) -> Dictionary:
	if tank_body == null or muzzle_point == null:
		return {}
	var turret_anchor := muzzle_point.get_parent_node_3d()
	var barrel_origin := muzzle_point.global_position - direction * 1.4
	if turret_anchor != null:
		barrel_origin = (
			turret_anchor.global_position
			+ turret_anchor.global_basis.y.normalized() * 0.12
		)
	var barrel_finish := ray_start + direction * 0.20
	if barrel_origin.distance_squared_to(barrel_finish) < 0.01:
		return {}
	var query := PhysicsRayQueryParameters3D.create(barrel_origin, barrel_finish, 1)
	query.exclude = _get_shot_exclusions()
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_3d().direct_space_state.intersect_ray(query)
