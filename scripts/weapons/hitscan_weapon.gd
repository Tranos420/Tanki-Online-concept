class_name HitscanWeapon
extends Node3D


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
	if shot_audio != null:
		shot_audio.stop()

	if muzzle_flash != null and ResourceLoader.exists(profile.muzzle_flash_texture_path):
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
	profile_changed.emit(profile)


func _physics_process(delta: float) -> void:
	cooldown_remaining = maxf(cooldown_remaining - delta, 0.0)
	if _charging:
		_charge_remaining = maxf(_charge_remaining - delta, 0.0)
		if is_zero_approx(_charge_remaining):
			_charging = false
			fire(false)
	if not player_control or profile == null:
		return
	var trigger_held := Input.is_action_pressed(&"fire")
	if profile.continuous_fire:
		_set_continuous_fire_active(trigger_held)
	if profile.requires_charge:
		if Input.is_action_just_pressed(&"fire") and cooldown_remaining <= 0.0 and not _charging:
			_start_charge()
	elif trigger_held and cooldown_remaining <= 0.0:
		fire()


func fire(play_audio: bool = true) -> void:
	if profile == null or tank_body == null or muzzle_point == null:
		return

	cooldown_remaining = profile.reload_time
	shots_fired += 1
	var direction := -muzzle_point.global_basis.z.normalized()
	if profile.spread_degrees > 0.0:
		var half_angle := deg_to_rad(profile.spread_degrees * 0.5)
		var local_direction := Vector3(
			tan(randf_range(-half_angle, half_angle)),
			tan(randf_range(-half_angle, half_angle)),
			-1.0
		).normalized()
		direction = (muzzle_point.global_basis * local_direction).normalized()
	var ray_start := muzzle_point.global_position + direction * 0.12
	var ray_end := ray_start + direction * profile.range_m
	if profile.alternate_barrels:
		_barrel_side *= -1.0
		ray_start += (
			muzzle_point.global_basis.x * _barrel_side * profile.barrel_offset_m
		)

	if muzzle_flash != null and not profile.continuous_fire:
		muzzle_flash.play_flash()
	if not profile.continuous_fire and play_audio:
		_play_one_shot_audio()

	var recoil := -direction * profile.recoil_impulse
	var recoil_offset := muzzle_point.global_position - tank_body.global_position
	tank_body.apply_impulse(recoil, recoil_offset)
	if profile.recoil_angular_multiplier > 1.0:
		tank_body.apply_torque_impulse(
			recoil_offset.cross(recoil)
			* (profile.recoil_angular_multiplier - 1.0)
		)
	fired.emit(profile.recoil_impulse, direction)
	if profile.shot_kind == WeaponProfile.ShotKind.PROJECTILE:
		_spawn_projectile(ray_start, direction)
		return

	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = [tank_body.get_rid()]
	query.collide_with_areas = false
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
	last_hit_name = collider.name if collider != null else "unknown"

	if collider is RigidBody3D:
		var hit_body := collider as RigidBody3D
		hit_body.apply_impulse(
			direction * profile.impact_impulse,
			hit_position - hit_body.global_position
		)

	if collider != null and collider.has_method("apply_damage"):
		collider.call("apply_damage", profile.damage, tank_body)

	_spawn_impact(hit_position, hit_normal)
	_spawn_impact_audio(hit_position)


func _spawn_projectile(position: Vector3, direction: Vector3) -> void:
	var projectile := PlasmaProjectile.new()
	_get_effect_parent().add_child(projectile)
	projectile.global_position = position
	projectile.configure(
		direction,
		profile.projectile_speed,
		profile.range_m,
		profile.impact_impulse,
		profile.damage,
		tank_body,
		profile.projectile_radius,
		_load_texture(profile.projectile_texture_path),
		profile.projectile_frames,
		profile.projectile_fps,
		profile.projectile_start_tint,
		profile.projectile_end_tint,
		_load_texture(profile.impact_texture_path),
		profile.impact_frames,
		profile.impact_fps,
		profile.impact_pixel_size
	)


func _spawn_impact(position: Vector3, normal: Vector3) -> void:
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


func _spawn_impact_audio(position: Vector3) -> void:
	if not ResourceLoader.exists(profile.impact_sound_path):
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = load(profile.impact_sound_path) as AudioStream
	player.volume_db = profile.shot_volume_db - 2.0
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
	_charging = false
	_charge_remaining = 0.0
	profile = new_profile
	cooldown_remaining = 0.0
	_ready()


func _start_charge() -> void:
	_charging = true
	_charge_remaining = profile.charge_time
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
		start, finish, texture, profile.beam_pixel_size, profile.beam_tint
	)


func get_reload_progress() -> float:
	if profile == null or profile.reload_time <= 0.0:
		return 1.0
	return 1.0 - clampf(cooldown_remaining / profile.reload_time, 0.0, 1.0)


func _play_one_shot_audio() -> void:
	if shot_audio == null or shot_audio.stream == null:
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = shot_audio.stream
	voice.volume_db = profile.shot_volume_db
	voice.max_distance = profile.audible_distance_m
	voice.unit_size = shot_audio.unit_size
	voice.finished.connect(voice.queue_free)
	add_child(voice)
	voice.play()


func _set_continuous_fire_active(active: bool) -> void:
	if _firebird_stream != null:
		_firebird_stream.emitting = active
	if shot_audio == null or shot_audio.stream == null:
		return
	if active and not shot_audio.playing:
		shot_audio.play()
	elif not active and shot_audio.playing:
		shot_audio.stop()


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


func _load_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D
