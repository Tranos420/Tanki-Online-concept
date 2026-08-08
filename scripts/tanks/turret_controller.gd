class_name TurretController
extends Node3D


@export var player_control: bool = true
@export_range(1.0, 360.0, 1.0) var rotation_speed_degrees: float = 52.0
@export_range(1.0, 720.0, 1.0) var centering_speed_degrees: float = 78.0

var last_input: float = 0.0


func _physics_process(delta: float) -> void:
	if not player_control:
		last_input = 0.0
		return

	last_input = Input.get_axis(&"turret_left", &"turret_right")
	if Input.is_action_pressed(&"center_turret"):
		rotation.y = _move_toward_angle(
			rotation.y,
			0.0,
			deg_to_rad(centering_speed_degrees) * delta
		)
	elif not is_zero_approx(last_input):
		rotation.y -= last_input * deg_to_rad(rotation_speed_degrees) * delta
		rotation.y = wrapf(rotation.y, -PI, PI)

	rotation.x = 0.0
	rotation.z = 0.0


func get_relative_angle_degrees() -> float:
	return rad_to_deg(rotation.y)


func _move_toward_angle(from: float, to: float, maximum_delta: float) -> float:
	var difference := wrapf(to - from, -PI, PI)
	return from + clampf(difference, -maximum_delta, maximum_delta)
