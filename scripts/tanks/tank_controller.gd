class_name TankController
extends RigidBody3D


@export var handling: TankHandlingProfile
@export var player_control: bool = true
@export var controller_enabled: bool = true
@export_range(0.0, 10000.0, 1.0) var mass_override_kg: float = 0.0
@export var reset_below_y: float = -12.0

var last_throttle: float = 0.0
var last_steering: float = 0.0
var last_tracks: Vector2 = Vector2.ZERO
var last_forward_speed: float = 0.0
var last_yaw_speed: float = 0.0
var last_contact_count: int = 0
var last_grounded: bool = false
var last_ground_normal: Vector3 = Vector3.UP

var _spawn_transform: Transform3D
var _reset_requested: bool = false
var _smoothed_steering: float = 0.0

@onready var turret_controller: TurretController = get_node_or_null(
	"SuspensionRig/TurretPivot"
) as TurretController
@onready var weapon: HitscanWeapon = get_node_or_null(
	"SuspensionRig/TurretPivot/Weapon"
) as HitscanWeapon
@onready var ground_check: RayCast3D = get_node_or_null("GroundCheck") as RayCast3D


func _ready() -> void:
	if handling == null:
		push_error("TankRoot requires a TankHandlingProfile resource.")
		set_physics_process(false)
		return

	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	apply_handling_profile(handling)
	mass = mass_override_kg if mass_override_kg > 0.0 else handling.mass_kg
	contact_monitor = true
	max_contacts_reported = maxi(max_contacts_reported, 12)
	can_sleep = false
	_spawn_transform = global_transform

	if turret_controller != null:
		turret_controller.player_control = player_control
	if weapon != null:
		weapon.player_control = player_control


func _physics_process(_delta: float) -> void:
	if player_control and Input.is_action_just_pressed(&"reset_tank"):
		_reset_requested = true
	if global_position.y < reset_below_y:
		_reset_requested = true


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if handling == null:
		return

	if _reset_requested:
		state.transform = _spawn_transform
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		var suspension := get_node_or_null("SuspensionRig")
		if suspension != null and suspension.has_method("reset_motion_state"):
			suspension.call("reset_motion_state")
		_reset_requested = false
		return

	last_contact_count = state.get_contact_count()
	if ground_check != null:
		ground_check.force_raycast_update()
		last_grounded = ground_check.is_colliding()
		if last_grounded:
			last_ground_normal = ground_check.get_collision_normal().normalized()
		else:
			last_ground_normal = Vector3.UP
	else:
		last_grounded = last_contact_count > 0
		last_ground_normal = Vector3.UP

	if player_control:
		last_throttle = Input.get_axis(&"move_backward", &"move_forward")
		last_steering = Input.get_axis(&"turn_left", &"turn_right")
	else:
		last_throttle = 0.0
		last_steering = 0.0

	var body_basis := state.transform.basis.orthonormalized()
	var body_forward := -body_basis.z
	var right := body_basis.x
	var local_up := body_basis.y
	var control_scale := 1.0 if last_grounded else handling.air_control
	var drive_forward := body_forward
	if last_grounded:
		var projected_forward := body_forward.slide(last_ground_normal)
		if projected_forward.length_squared() > 0.001:
			drive_forward = projected_forward.normalized()

	var steering_rate := (
		handling.steering_fade_in
		if absf(last_steering) > absf(_smoothed_steering)
		else handling.steering_fade_out
	)
	_smoothed_steering = move_toward(
		_smoothed_steering, last_steering, steering_rate * state.step
	)
	last_tracks = TankTrackMixer.mix(
		last_throttle, _smoothed_steering, handling.moving_track_mix
	)

	if controller_enabled:
		_apply_longitudinal_control(state, drive_forward, local_up, control_scale)
		_apply_turn_control(state, local_up, control_scale)
	elif last_grounded:
		_apply_passive_ground_resistance(state, local_up)
	# Every grounded hull resists sideways skating after an impact. The reduced
	# grip used for arcade drifting is reserved for the controlled tank while it
	# is accelerating and steering at the same time.
	_apply_lateral_grip(state, right, control_scale if controller_enabled else 1.0)
	# Preserve launch momentum in the air. Ground control must not behave like
	# invisible brakes after leaving a ramp.
	_apply_stability(state, local_up, 1.0 if last_grounded else 0.12)

	last_forward_speed = state.linear_velocity.dot(body_forward)
	last_yaw_speed = state.angular_velocity.dot(local_up)


func _apply_longitudinal_control(
	state: PhysicsDirectBodyState3D,
	forward: Vector3,
	local_up: Vector3,
	control_scale: float
) -> void:
	var current_speed := state.linear_velocity.dot(forward)
	var target_speed := handling.get_speed_for_input(last_throttle)
	var speed_error := target_speed - current_speed
	var desired_acceleration := speed_error * handling.input_responsiveness
	var acceleration_limit := handling.get_acceleration_for_input(last_throttle)
	if (
		not is_zero_approx(target_speed)
		and absf(current_speed) > 0.25
		and signf(target_speed) != signf(current_speed)
	):
		acceleration_limit = handling.braking
	elif is_zero_approx(last_throttle):
		acceleration_limit = handling.coast_deceleration
	desired_acceleration = clampf(
		desired_acceleration,
		-acceleration_limit,
		acceleration_limit
	)

	var slope_multiplier := (
		handling.slope_traction_multiplier if last_grounded else 1.0
	)
	var contact_multiplier := 1.0
	if absf(last_throttle) > 0.05 and _is_touching_another_tank():
		contact_multiplier = handling.push_force_multiplier
	var force := (
		forward
		* desired_acceleration
		* mass
		* handling.traction
		* slope_multiplier
		* contact_multiplier
	)
	var force_offset := -local_up * handling.drive_force_application_depth
	state.apply_force(force * control_scale, force_offset)


func _apply_lateral_grip(
	state: PhysicsDirectBodyState3D,
	right: Vector3,
	control_scale: float
) -> void:
	var lateral_speed := state.linear_velocity.dot(right)
	var speed_ratio := clampf(
		absf(last_forward_speed) / maxf(handling.maximum_speed, 0.1), 0.0, 1.0
	)
	var actively_drifting := (
		player_control
		and controller_enabled
		and absf(last_throttle) > 0.05
		and absf(_smoothed_steering) > 0.05
	)
	var drift_grip := 1.0
	if actively_drifting:
		drift_grip -= (
			absf(_smoothed_steering) * speed_ratio * handling.steering_drift
		)
	var desired_acceleration := clampf(
		-lateral_speed * handling.lateral_grip * drift_grip,
		-handling.maximum_lateral_acceleration,
		handling.maximum_lateral_acceleration
	)
	state.apply_central_force(right * desired_acceleration * mass * control_scale)


func _apply_passive_ground_resistance(
	state: PhysicsDirectBodyState3D,
	local_up: Vector3
) -> void:
	var planar_velocity := state.linear_velocity.slide(local_up)
	if planar_velocity.length_squared() <= 0.0001:
		return
	var deceleration := handling.passive_ground_deceleration
	if _is_touching_another_tank():
		deceleration = handling.passive_push_deceleration
	var speed_change := minf(planar_velocity.length(), deceleration * state.step)
	state.apply_central_force(
		-planar_velocity.normalized() * speed_change / state.step * mass
	)


func _is_touching_another_tank() -> bool:
	for body: Node3D in get_colliding_bodies():
		if body is TankController:
			return true
	return false


func _apply_turn_control(
	state: PhysicsDirectBodyState3D,
	local_up: Vector3,
	control_scale: float
) -> void:
	var yaw_input := TankTrackMixer.yaw_command(last_tracks)
	var speed_degrees := handling.turn_speed_degrees
	if absf(last_throttle) <= 0.05:
		speed_degrees = handling.pivot_speed_degrees
	else:
		speed_degrees = handling.moving_turn_speed_degrees

	var target_yaw_speed := yaw_input * deg_to_rad(speed_degrees)
	var current_yaw_speed := state.angular_velocity.dot(local_up)
	var desired_acceleration := (
		(target_yaw_speed - current_yaw_speed) * handling.angular_responsiveness
	)
	desired_acceleration = clampf(
		desired_acceleration,
		-handling.maximum_yaw_acceleration,
		handling.maximum_yaw_acceleration
	)
	state.apply_torque(
		local_up
		* desired_acceleration
		* mass
		* handling.turn_inertia_factor
		* control_scale
	)


func _apply_stability(
	state: PhysicsDirectBodyState3D,
	local_up: Vector3,
	control_scale: float
) -> void:
	var yaw_velocity := local_up * state.angular_velocity.dot(local_up)
	var roll_pitch_velocity := state.angular_velocity - yaw_velocity
	var target_up := last_ground_normal if last_grounded else Vector3.UP
	var upright_error := local_up.cross(target_up)
	state.apply_torque(
		(
			upright_error * mass * handling.upright_spring
			- roll_pitch_velocity * mass * handling.roll_pitch_damping
		)
		* control_scale
	)


func request_reset() -> void:
	_reset_requested = true


func apply_handling_profile(new_handling: TankHandlingProfile) -> void:
	if new_handling == null:
		return
	handling = new_handling
	mass = handling.mass_kg
	center_of_mass = handling.center_of_mass
	var hull_collider := get_node_or_null("HullCollider") as CollisionShape3D
	if hull_collider != null:
		hull_collider.scale = handling.collider_scale


func get_speed_kph() -> float:
	return last_forward_speed * 3.6


func get_yaw_speed_degrees() -> float:
	return rad_to_deg(last_yaw_speed)
