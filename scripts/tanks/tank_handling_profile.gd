class_name TankHandlingProfile
extends Resource


@export_group("Body")
@export_range(100.0, 10000.0, 10.0) var mass_kg: float = 1350.0
@export var center_of_mass: Vector3 = Vector3(0.0, 0.30, 0.12)

@export_group("Linear movement")
@export_range(0.1, 30.0, 0.1) var acceleration: float = 12.5
@export_range(0.1, 30.0, 0.1) var reverse_acceleration: float = 10.0
@export_range(0.1, 40.0, 0.1) var maximum_speed: float = 13.5
@export_range(0.1, 40.0, 0.1) var reverse_speed: float = 8.0
@export_range(0.1, 40.0, 0.1) var braking: float = 16.0
@export_range(0.1, 30.0, 0.1) var input_responsiveness: float = 8.5
@export_range(0.0, 2.0, 0.01) var drive_force_application_depth: float = 0.48
@export_range(1.0, 3.0, 0.01) var slope_traction_multiplier: float = 1.18

@export_group("Turning")
@export_range(1.0, 360.0, 1.0) var turn_speed_degrees: float = 105.0
@export_range(1.0, 360.0, 1.0) var moving_turn_speed_degrees: float = 88.0
@export_range(1.0, 360.0, 1.0) var pivot_speed_degrees: float = 112.0
@export_range(0.0, 1.0, 0.01) var moving_track_mix: float = 0.65
@export_range(0.1, 40.0, 0.1) var angular_responsiveness: float = 11.0
@export_range(0.1, 60.0, 0.1) var maximum_yaw_acceleration: float = 22.0
@export_range(0.1, 20.0, 0.1) var turn_inertia_factor: float = 4.2

@export_group("Traction and stability")
@export_range(0.0, 4.0, 0.01) var traction: float = 1.35
@export_range(0.0, 40.0, 0.1) var lateral_grip: float = 8.5
@export_range(0.0, 60.0, 0.1) var maximum_lateral_acceleration: float = 20.0
@export_range(0.0, 20.0, 0.1) var roll_pitch_damping: float = 4.0
@export_range(0.0, 60.0, 0.1) var upright_spring: float = 18.0
@export_range(0.0, 1.0, 0.01) var air_control: float = 0.08


func get_speed_for_input(throttle: float) -> float:
	if throttle >= 0.0:
		return throttle * maximum_speed
	return throttle * reverse_speed


func get_acceleration_for_input(throttle: float) -> float:
	if is_zero_approx(throttle):
		return braking
	if throttle > 0.0:
		return acceleration
	return reverse_acceleration
