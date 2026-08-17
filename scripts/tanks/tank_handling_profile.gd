class_name TankHandlingProfile
extends Resource


@export_group("Identity")
@export var hull_id: String = "viking"
@export var display_name: String = "Viking / Medium"


@export_group("Body")
@export_range(100.0, 10000.0, 10.0) var mass_kg: float = 1350.0
@export var center_of_mass: Vector3 = Vector3(0.0, 0.30, 0.12)
@export var collider_scale: Vector3 = Vector3.ONE
@export_range(0.4, 3.5, 0.05) var aim_target_height: float = 1.25

@export_group("Linear movement")
@export_range(0.1, 30.0, 0.1) var acceleration: float = 12.5
@export_range(0.1, 30.0, 0.1) var reverse_acceleration: float = 10.0
@export_range(0.1, 40.0, 0.1) var maximum_speed: float = 13.5
@export_range(0.1, 40.0, 0.1) var reverse_speed: float = 8.0
@export_range(0.1, 40.0, 0.1) var braking: float = 16.0
@export_range(0.1, 40.0, 0.1) var direction_change_braking: float = 10.0
@export_range(0.1, 30.0, 0.1) var coast_deceleration: float = 5.0
@export_range(0.1, 30.0, 0.1) var passive_ground_deceleration: float = 7.5
@export_range(0.0, 10.0, 0.1) var passive_push_deceleration: float = 0.8
@export_range(1.0, 3.0, 0.05) var push_force_multiplier: float = 1.65
@export_range(0.2, 5.0, 0.1) var contact_push_speed: float = 1.4
@export_range(0.1, 30.0, 0.1) var contact_braking: float = 12.0
@export_range(0.1, 30.0, 0.1) var input_responsiveness: float = 8.5
@export_range(0.1, 30.0, 0.1) var throttle_fade_in: float = 7.0
@export_range(0.1, 30.0, 0.1) var throttle_reverse_fade: float = 2.8
@export_range(0.1, 30.0, 0.1) var throttle_release_fade: float = 12.0
@export_range(0.0, 2.0, 0.01) var drive_force_application_depth: float = 0.48
@export_range(1.0, 3.0, 0.01) var slope_traction_multiplier: float = 1.18
@export_range(0.0, 1.0, 0.01) var landing_momentum_retention: float = 0.90

@export_group("Turning")
@export_range(1.0, 360.0, 1.0) var turn_speed_degrees: float = 105.0
@export_range(1.0, 360.0, 1.0) var moving_turn_speed_degrees: float = 88.0
@export_range(1.0, 360.0, 1.0) var pivot_speed_degrees: float = 112.0
@export_range(0.0, 1.0, 0.01) var moving_track_mix: float = 0.65
@export_range(0.1, 40.0, 0.1) var angular_responsiveness: float = 11.0
@export_range(0.1, 60.0, 0.1) var maximum_yaw_acceleration: float = 22.0
@export_range(0.1, 20.0, 0.1) var turn_inertia_factor: float = 4.2
@export_range(0.1, 30.0, 0.1) var steering_fade_in: float = 10.0
@export_range(0.1, 30.0, 0.1) var steering_fade_out: float = 16.0
@export_range(0.1, 30.0, 0.1) var high_speed_steering_fade_out: float = 6.0

@export_group("Traction and stability")
@export_range(0.0, 4.0, 0.01) var traction: float = 1.35
@export_range(0.0, 40.0, 0.1) var lateral_grip: float = 8.5
@export_range(0.0, 60.0, 0.1) var maximum_lateral_acceleration: float = 20.0
@export_range(0.0, 0.9, 0.01) var steering_drift: float = 0.28
@export_range(0.0, 20.0, 0.1) var roll_pitch_damping: float = 4.0
@export_range(0.0, 60.0, 0.1) var upright_spring: float = 18.0
@export_range(0.0, 1.0, 0.01) var air_control: float = 0.08

@export_group("Visual suspension")
@export_range(0.0, 1.0, 0.01) var acceleration_pitch_response: float = 0.34
@export_range(0.0, 10.0, 0.1) var maximum_visual_pitch_degrees: float = 5.0
@export_range(0.0, 2.0, 0.01) var recoil_visual_response: float = 1.0
@export_range(0.1, 2.0, 0.01) var recoil_angular_response: float = 0.75
@export_range(0.1, 1.5, 0.01) var weapon_impact_response: float = 1.0

@export_group("Combat")
@export_range(100.0, 5000.0, 10.0) var maximum_health: float = 1000.0
@export_range(0.1, 3.0, 0.05) var armor_factor: float = 1.0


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
