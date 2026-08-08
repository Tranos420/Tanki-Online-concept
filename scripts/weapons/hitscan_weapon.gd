class_name HitscanWeapon
extends Node3D


signal fired(recoil_impulse: float, shot_direction: Vector3)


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

@onready var tank_body: RigidBody3D = get_node_or_null(tank_body_path) as RigidBody3D
@onready var muzzle_point: Marker3D = get_node_or_null(muzzle_point_path) as Marker3D
@onready var muzzle_flash: MuzzleFlash = get_node_or_null(muzzle_flash_path) as MuzzleFlash
@onready var shot_audio: AudioStreamPlayer3D = get_node_or_null(shot_audio_path) as AudioStreamPlayer3D


func _ready() -> void:
	if profile == null:
		push_error("HitscanWeapon requires a WeaponProfile resource.")
		return

	if muzzle_flash != null and ResourceLoader.exists(profile.muzzle_flash_texture_path):
		muzzle_flash.texture = load(profile.muzzle_flash_texture_path) as Texture2D
		muzzle_flash.pixel_size = profile.muzzle_pixel_size

	if shot_audio != null and ResourceLoader.exists(profile.shot_sound_path):
		shot_audio.stream = load(profile.shot_sound_path) as AudioStream
		shot_audio.volume_db = profile.shot_volume_db
		shot_audio.max_distance = profile.audible_distance_m


func _physics_process(delta: float) -> void:
	cooldown_remaining = maxf(cooldown_remaining - delta, 0.0)
	if (
		player_control
		and cooldown_remaining <= 0.0
		and Input.is_action_pressed(&"fire")
	):
		fire()


func fire() -> void:
	if profile == null or tank_body == null or muzzle_point == null:
		return

	cooldown_remaining = profile.reload_time
	shots_fired += 1
	var direction := -muzzle_point.global_basis.z.normalized()
	var ray_start := muzzle_point.global_position + direction * 0.12
	var ray_end := ray_start + direction * profile.range_m
	if profile.alternate_barrels:
		_barrel_side *= -1.0
		ray_start += muzzle_point.global_basis.x * _barrel_side * 0.34

	if muzzle_flash != null:
		muzzle_flash.play_flash()
	if shot_audio != null:
		shot_audio.play()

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
		return

	var hit_position: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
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
		profile.projectile_radius
	)


func _spawn_impact(position: Vector3, normal: Vector3) -> void:
	if not ResourceLoader.exists(profile.impact_texture_path):
		return
	var effect := ImpactFlipbook.new()
	effect.configure(
		load(profile.impact_texture_path) as Texture2D,
		profile.impact_frames,
		profile.impact_fps,
		profile.impact_pixel_size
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
