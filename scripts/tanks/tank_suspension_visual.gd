class_name TankSuspensionVisual
extends Node3D


@export var tank_body_path: NodePath = NodePath("..")
@export var weapon_path: NodePath = NodePath("TurretPivot/Weapon")
@export_range(0.0, 1.0, 0.01) var pitch_degrees_per_acceleration: float = 0.22
@export_range(0.0, 10.0, 0.1) var maximum_pitch_degrees: float = 3.6
@export_range(0.0, 0.05, 0.001) var heave_per_acceleration: float = 0.007
@export_range(0.0, 0.5, 0.01) var maximum_heave: float = 0.07
@export_range(0.0, 30.0, 0.1) var recoil_rock_degrees_per_second: float = 6.4
@export_range(0.0, 1.0, 0.01) var recoil_heave_speed: float = 0.07
@export_range(1.0, 100.0, 0.5) var spring_strength: float = 23.0
@export_range(0.1, 30.0, 0.1) var spring_damping: float = 6.2

var _tank: TankController
var _previous_forward_speed: float = 0.0
var _pitch: float = 0.0
var _pitch_velocity: float = 0.0
var _roll: float = 0.0
var _roll_velocity: float = 0.0
var _heave: float = 0.0
var _heave_velocity: float = 0.0
var _previous_landing_impact: float = 0.0
var _wreck_mode: bool = false
var _wreck_offset: Vector3 = Vector3.ZERO
var _wreck_offset_velocity: Vector3 = Vector3.ZERO
var _wreck_yaw: float = 0.0
var _wreck_yaw_velocity: float = 0.0


func _ready() -> void:
	_tank = get_node_or_null(tank_body_path) as TankController
	var weapon := get_node_or_null(weapon_path) as HitscanWeapon
	if weapon != null:
		weapon.fired.connect(_on_weapon_fired)
	if _tank != null:
		_previous_forward_speed = _get_forward_speed()


func _physics_process(delta: float) -> void:
	if _tank == null or delta <= 0.0:
		return
	if _wreck_mode or not _tank.is_alive:
		# The physics root stays fixed, but the complete visible hull receives one
		# obvious blast kick. A spring brings it back without the old endless glide.
		_pitch_velocity += (-_pitch * 11.5 - _pitch_velocity * 5.2) * delta
		_roll_velocity += (-_roll * 11.5 - _roll_velocity * 5.2) * delta
		_heave_velocity += (-_heave * 14.0 - _heave_velocity * 5.8) * delta
		_wreck_yaw_velocity += (-_wreck_yaw * 10.0 - _wreck_yaw_velocity * 5.4) * delta
		_wreck_offset_velocity += (
			-_wreck_offset * 12.0 - _wreck_offset_velocity * 5.6
		) * delta
		_pitch += _pitch_velocity * delta
		_roll += _roll_velocity * delta
		_heave += _heave_velocity * delta
		_wreck_yaw += _wreck_yaw_velocity * delta
		_wreck_offset += _wreck_offset_velocity * delta
		rotation = Vector3(_pitch, _wreck_yaw, _roll)
		position = _wreck_offset + Vector3.UP * _heave
		return

	var forward_speed := _get_forward_speed()
	var longitudinal_acceleration := clampf(
		(forward_speed - _previous_forward_speed) / delta,
		-30.0,
		30.0
	)
	_previous_forward_speed = forward_speed

	var pitch_response := pitch_degrees_per_acceleration
	var pitch_limit := maximum_pitch_degrees
	if _tank.handling != null:
		pitch_response = _tank.handling.acceleration_pitch_response
		pitch_limit = _tank.handling.maximum_visual_pitch_degrees
	var target_pitch := deg_to_rad(clampf(
		longitudinal_acceleration * pitch_response,
		-pitch_limit,
		pitch_limit
	))
	var target_heave := -minf(
		absf(longitudinal_acceleration) * heave_per_acceleration,
		maximum_heave
	)
	var target_roll := deg_to_rad(clampf(
		-_tank.last_yaw_speed * absf(forward_speed) * 0.30,
		-4.6,
		4.6
	))
	if _tank.last_landing_impact > 0.01 and _previous_landing_impact <= 0.01:
		var landing_kick := clampf(_tank.last_landing_impact, 0.0, 12.0)
		_pitch_velocity += deg_to_rad(landing_kick * 0.72)
		_roll_velocity += deg_to_rad(
			clampf(_tank.last_yaw_speed * landing_kick * 0.24, -4.0, 4.0)
		)
		_heave_velocity -= landing_kick * 0.012
	_previous_landing_impact = _tank.last_landing_impact

	_pitch_velocity += (
		(target_pitch - _pitch) * spring_strength
		- _pitch_velocity * spring_damping
	) * delta
	_roll_velocity += (
		(target_roll - _roll) * spring_strength
		- _roll_velocity * spring_damping
	) * delta
	_heave_velocity += (
		(target_heave - _heave) * spring_strength
		- _heave_velocity * spring_damping
	) * delta

	_pitch += _pitch_velocity * delta
	_roll += _roll_velocity * delta
	_heave += _heave_velocity * delta
	rotation = Vector3(_pitch, 0.0, _roll)
	position.y = _heave

func _get_forward_speed() -> float:
	return _tank.linear_velocity.dot(-_tank.global_basis.z.normalized())


func reset_motion_state() -> void:
	_wreck_mode = false
	_wreck_offset = Vector3.ZERO
	_wreck_offset_velocity = Vector3.ZERO
	_wreck_yaw = 0.0
	_wreck_yaw_velocity = 0.0
	_previous_forward_speed = 0.0
	_pitch = 0.0
	_pitch_velocity = 0.0
	_roll = 0.0
	_roll_velocity = 0.0
	_heave = 0.0
	_heave_velocity = 0.0
	_previous_landing_impact = 0.0
	rotation = Vector3.ZERO
	position = Vector3.ZERO


func _on_weapon_fired(recoil_impulse: float, shot_direction: Vector3) -> void:
	if _tank == null or not _tank.is_alive:
		return
	var local_direction := _tank.global_basis.inverse() * shot_direction
	var response := (
		_tank.handling.recoil_visual_response if _tank.handling != null else 1.0
	)
	# Previously every weapon rocked the suspension by the same amount because
	# recoil_impulse was ignored. Railgun now produces a readable Wasp kick,
	# while Twins and Firebird remain subtle.
	var weapon_scale := clampf(recoil_impulse / 660.0, 0.16, 2.55)
	response *= weapon_scale
	_pitch_velocity += (
		deg_to_rad(recoil_rock_degrees_per_second) * -local_direction.z * response
	)
	_roll_velocity += (
		deg_to_rad(recoil_rock_degrees_per_second) * local_direction.x * response
	)
	_heave_velocity -= recoil_heave_speed * response
	# The turret is rigidly mounted to the hull. Weapon recoil rocks and nudges
	# the whole tank only; it must never pitch the turret independently.


func play_wreck_impact(world_direction: Vector3, strength: float) -> void:
	if _tank == null:
		return
	_wreck_mode = true
	_previous_forward_speed = 0.0
	var local_direction := _tank.global_basis.inverse() * world_direction.normalized()
	var kick := clampf(strength, 0.25, 1.0)
	_pitch_velocity = deg_to_rad(13.0 + kick * 13.0) * -local_direction.z
	_roll_velocity = deg_to_rad(16.0 + kick * 18.0) * local_direction.x
	_heave_velocity = 0.72 + 0.78 * kick
	_wreck_yaw_velocity = deg_to_rad(8.0 + 9.0 * kick) * signf(local_direction.x + 0.01)
	_wreck_offset_velocity = Vector3(local_direction.x, 0.0, local_direction.z) * (
		0.72 + kick * 0.72
	)
