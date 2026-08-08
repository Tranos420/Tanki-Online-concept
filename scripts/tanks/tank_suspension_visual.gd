class_name TankSuspensionVisual
extends Node3D


@export var tank_body_path: NodePath = NodePath("..")
@export var weapon_path: NodePath = NodePath("TurretPivot/Weapon")
@export_range(0.0, 1.0, 0.01) var pitch_degrees_per_acceleration: float = 0.22
@export_range(0.0, 10.0, 0.1) var maximum_pitch_degrees: float = 3.6
@export_range(0.0, 0.05, 0.001) var heave_per_acceleration: float = 0.007
@export_range(0.0, 0.5, 0.01) var maximum_heave: float = 0.07
@export_range(0.0, 30.0, 0.1) var recoil_rock_degrees_per_second: float = 10.0
@export_range(0.0, 1.0, 0.01) var recoil_heave_speed: float = 0.12
@export_range(1.0, 100.0, 0.5) var spring_strength: float = 42.0
@export_range(0.1, 30.0, 0.1) var spring_damping: float = 9.5

var _tank: TankController
var _previous_forward_speed: float = 0.0
var _pitch: float = 0.0
var _pitch_velocity: float = 0.0
var _roll: float = 0.0
var _roll_velocity: float = 0.0
var _heave: float = 0.0
var _heave_velocity: float = 0.0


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

	_pitch_velocity += (
		(target_pitch - _pitch) * spring_strength
		- _pitch_velocity * spring_damping
	) * delta
	_roll_velocity += (
		-_roll * spring_strength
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
	_previous_forward_speed = 0.0
	_pitch = 0.0
	_pitch_velocity = 0.0
	_roll = 0.0
	_roll_velocity = 0.0
	_heave = 0.0
	_heave_velocity = 0.0
	rotation = Vector3.ZERO
	position.y = 0.0


func _on_weapon_fired(_recoil_impulse: float, shot_direction: Vector3) -> void:
	if _tank == null:
		return
	var local_direction := _tank.global_basis.inverse() * shot_direction
	var response := (
		_tank.handling.recoil_visual_response if _tank.handling != null else 1.0
	)
	_pitch_velocity += (
		deg_to_rad(recoil_rock_degrees_per_second) * -local_direction.z * response
	)
	_roll_velocity += (
		deg_to_rad(recoil_rock_degrees_per_second) * local_direction.x * response
	)
	_heave_velocity -= recoil_heave_speed * response
