class_name TankController
extends RigidBody3D

signal health_changed(current: float, maximum: float)
signal died(victim: TankController, attacker: TankController)
signal powerup_changed(kind: String, seconds_remaining: float)

@export var handling: TankHandlingProfile
@export var player_control: bool = true
@export var controller_enabled: bool = true
@export_range(0.0, 10000.0, 1.0) var mass_override_kg: float = 0.0
@export var reset_below_y: float = -12.0
@export var team_id: int = 1
@export var combat_name: String = "Tank"

var last_throttle: float = 0.0
var last_steering: float = 0.0
var last_tracks: Vector2 = Vector2.ZERO
var last_forward_speed: float = 0.0
var last_yaw_speed: float = 0.0
var last_contact_count: int = 0
var last_grounded: bool = false
var last_ground_normal: Vector3 = Vector3.UP
var last_landing_impact: float = 0.0
var ai_throttle: float = 0.0
var ai_steering: float = 0.0
var current_health: float = 1000.0
var is_alive: bool = true
var damage_multiplier: float = 1.0
var armor_multiplier: float = 1.0
var speed_multiplier: float = 1.0
var _powerup_timers: Dictionary = {}

var _spawn_transform: Transform3D
var _reset_requested: bool = false
var _smoothed_steering: float = 0.0
var _drive_throttle: float = 0.0
var _weapon_impact_recovery_remaining: float = 0.0
var _weapon_recoil_stability_remaining: float = 0.0
var _normal_gravity_scale: float = 1.0
var _airborne_time: float = 0.0
var _airborne_planar_velocity: Vector3 = Vector3.ZERO
var _airborne_vertical_speed: float = 0.0
var _burn_remaining: float = 0.0
var _burn_damage_per_second: float = 0.0
var _burn_attacker: TankController
var _burn_visual_heat: float = 0.0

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
	_normal_gravity_scale = gravity_scale
	_spawn_transform = global_transform
	current_health = handling.maximum_health
	add_to_group(&"damageable_tanks")

	if turret_controller != null:
		turret_controller.player_control = player_control
	if weapon != null:
		weapon.player_control = player_control


func _physics_process(delta: float) -> void:
	_update_powerups(delta)
	_update_burning(delta)
	_weapon_impact_recovery_remaining = maxf(
		_weapon_impact_recovery_remaining - delta, 0.0
	)
	_weapon_recoil_stability_remaining = maxf(
		_weapon_recoil_stability_remaining - delta, 0.0
	)
	# Gravity stays physical after weapon impacts. Recovery is now handled by
	# roll/pitch damping, so the hull can rock without feeling weightless.
	gravity_scale = move_toward(gravity_scale, _normal_gravity_scale, delta * 4.0)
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
		_drive_throttle = 0.0
		_smoothed_steering = 0.0
		_airborne_time = 0.0
		_airborne_planar_velocity = Vector3.ZERO
		_weapon_recoil_stability_remaining = 0.0
		last_landing_impact = 0.0
		var suspension := get_node_or_null("SuspensionRig")
		if suspension != null and suspension.has_method("reset_motion_state"):
			suspension.call("reset_motion_state")
		_reset_requested = false
		return

	var was_grounded := last_grounded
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

	if player_control and is_alive:
		last_throttle = Input.get_axis(&"move_backward", &"move_forward")
		last_steering = Input.get_axis(&"turn_left", &"turn_right")
	elif controller_enabled and is_alive:
		last_throttle = clampf(ai_throttle, -1.0, 1.0)
		last_steering = clampf(ai_steering, -1.0, 1.0)
	else:
		last_throttle = 0.0
		last_steering = 0.0

	var throttle_rate := handling.throttle_fade_in
	if absf(last_throttle) <= 0.01:
		throttle_rate = handling.throttle_release_fade
	elif (
		absf(_drive_throttle) > 0.01
		and signf(last_throttle) != signf(_drive_throttle)
	):
		throttle_rate = handling.throttle_reverse_fade
	_drive_throttle = move_toward(
		_drive_throttle, last_throttle, throttle_rate * state.step
	)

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
	var speed_ratio := clampf(
		absf(state.linear_velocity.dot(body_forward))
		/ maxf(handling.maximum_speed, 0.1),
		0.0,
		1.0
	)
	if (
		absf(last_steering) < absf(_smoothed_steering)
		and speed_ratio > 0.55
		and absf(_drive_throttle) > 0.05
	):
		steering_rate = handling.high_speed_steering_fade_out
	_smoothed_steering = move_toward(
		_smoothed_steering, last_steering, steering_rate * state.step
	)
	last_tracks = TankTrackMixer.mix(
		_drive_throttle, _smoothed_steering, handling.moving_track_mix
	)

	if not last_grounded:
		_airborne_time += state.step
		var airborne_planar := state.linear_velocity.slide(Vector3.UP)
		if airborne_planar.length_squared() > 0.01:
			_airborne_planar_velocity = airborne_planar
		_airborne_vertical_speed = state.linear_velocity.y
		last_landing_impact = 0.0
	elif not was_grounded and _airborne_time > 0.08:
		_preserve_landing_momentum(state, local_up)
		last_landing_impact = maxf(-_airborne_vertical_speed, 0.0)
		_airborne_time = 0.0
	else:
		last_landing_impact = move_toward(last_landing_impact, 0.0, state.step * 18.0)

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
	# A short launch-assist keeps the authored ramps predictable, then the
	# hull is free to carry real angular momentum in the air. A harsher custom
	# ramp can therefore roll a tank while the supplied ramps do not.
	var stability_scale := 1.0
	if not last_grounded:
		stability_scale = 0.12 if _airborne_time < 0.24 else 0.018
	if _weapon_impact_recovery_remaining > 0.0:
		stability_scale *= 0.58 if last_grounded else 0.72
	if _weapon_recoil_stability_remaining > 0.0:
		# Firing stabilisation is strongest on a slope/edge: the hull still moves
		# back from recoil, but Smoky or Railgun cannot instantly tip a light hull.
		stability_scale = maxf(stability_scale, 1.28 if last_grounded else 0.62)
	_apply_stability(state, local_up, stability_scale)

	last_forward_speed = state.linear_velocity.dot(body_forward)
	last_yaw_speed = state.angular_velocity.dot(local_up)


func _apply_longitudinal_control(
	state: PhysicsDirectBodyState3D,
	forward: Vector3,
	local_up: Vector3,
	control_scale: float
) -> void:
	var current_speed := state.linear_velocity.dot(forward)
	var target_speed := handling.get_speed_for_input(_drive_throttle) * speed_multiplier
	var touching_tank := absf(last_throttle) > 0.05 and _is_touching_another_tank()
	# Tanki-style pushing is deliberate and slow. Contact does not remove drive
	# force, but it caps the combined motion to roughly 5 km/h for Viking.
	if touching_tank:
		target_speed = signf(last_throttle) * minf(
			absf(target_speed), handling.contact_push_speed
		)
	var speed_error := target_speed - current_speed
	var desired_acceleration := speed_error * handling.input_responsiveness
	var acceleration_limit := handling.get_acceleration_for_input(_drive_throttle)
	if (
		not is_zero_approx(target_speed)
		and absf(current_speed) > 0.25
		and signf(target_speed) != signf(current_speed)
	):
		acceleration_limit = handling.direction_change_braking
	elif is_zero_approx(last_throttle):
		acceleration_limit = handling.coast_deceleration
	elif touching_tank and absf(current_speed) > handling.contact_push_speed:
		acceleration_limit = handling.contact_braking
	desired_acceleration = clampf(
		desired_acceleration,
		-acceleration_limit,
		acceleration_limit
	)

	var slope_multiplier := (
		handling.slope_traction_multiplier if last_grounded else 1.0
	)
	var contact_multiplier := 1.0
	if touching_tank:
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
		and absf(_drive_throttle) > 0.05
		and absf(_smoothed_steering) > 0.05
	)
	var drift_grip := 1.0
	if actively_drifting:
		var steering_intensity := lerpf(
			0.32, 1.0, clampf(absf(_smoothed_steering), 0.0, 1.0)
		)
		var drift_intensity := smoothstep(0.42, 1.0, speed_ratio) * steering_intensity
		drift_grip -= drift_intensity * handling.steering_drift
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
	if absf(_drive_throttle) <= 0.05:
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


func _preserve_landing_momentum(
	state: PhysicsDirectBodyState3D,
	local_up: Vector3
) -> void:
	if _airborne_planar_velocity.length_squared() <= 0.01:
		return
	var landing_direction := _airborne_planar_velocity.normalized()
	var retained_speed := (
		_airborne_planar_velocity.length() * handling.landing_momentum_retention
	)
	var current_along_landing := state.linear_velocity.dot(landing_direction)
	if current_along_landing >= retained_speed:
		return
	# Restore only the forward momentum eaten by the landing collision. Vertical
	# velocity and sideways grip remain physical, so ramps still rock the hull.
	state.linear_velocity += (
		landing_direction * (retained_speed - current_along_landing)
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


func apply_weapon_impact(impulse: Vector3, offset: Vector3) -> void:
	var response := handling.weapon_impact_response if handling != null else 1.0
	apply_impulse(impulse * response, offset * response)
	_weapon_impact_recovery_remaining = 0.65


func apply_weapon_recoil(impulse: Vector3, offset: Vector3) -> void:
	# Apply the kick below the muzzle lever arm. The central impulse gives the
	# visible backward nudge while the reduced offset prevents cartoon flips.
	apply_impulse(impulse, offset * 0.34)
	_weapon_recoil_stability_remaining = 0.62


func set_world_spawn(new_transform: Transform3D) -> void:
	_spawn_transform = new_transform
	global_transform = new_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_weapon_impact_recovery_remaining = 0.0
	_weapon_recoil_stability_remaining = 0.0
	gravity_scale = _normal_gravity_scale
	_smoothed_steering = 0.0
	_drive_throttle = 0.0
	_airborne_time = 0.0
	_airborne_planar_velocity = Vector3.ZERO
	last_landing_impact = 0.0
	last_throttle = 0.0
	last_steering = 0.0
	var suspension := get_node_or_null("SuspensionRig")
	if suspension != null and suspension.has_method("reset_motion_state"):
		suspension.call("reset_motion_state")


func apply_handling_profile(new_handling: TankHandlingProfile) -> void:
	if new_handling == null:
		return
	var previous_maximum := handling.maximum_health if handling != null else new_handling.maximum_health
	var health_ratio := clampf(current_health / maxf(previous_maximum, 1.0), 0.0, 1.0)
	handling = new_handling
	mass = handling.mass_kg
	center_of_mass = handling.center_of_mass
	var hull_collider := get_node_or_null("HullCollider") as CollisionShape3D
	if hull_collider != null:
		hull_collider.scale = handling.collider_scale
	var hull_hitbox := get_node_or_null("HullDamageHitbox") as Area3D
	if hull_hitbox != null:
		hull_hitbox.scale = handling.collider_scale
	# Preserve damage percentage across a hull swap. Full Wasp -> full Mammoth
	# becomes full Mammoth, while a 40% damaged hull remains 40% damaged.
	current_health = handling.maximum_health * health_ratio
	health_changed.emit(current_health, handling.maximum_health)


func get_speed_kph() -> float:
	return last_forward_speed * 3.6


func get_yaw_speed_degrees() -> float:
	return rad_to_deg(last_yaw_speed)


func get_damage_multiplier() -> float:
	return damage_multiplier


func get_aim_point() -> Vector3:
	return global_position + global_basis.y.normalized() * handling.aim_target_height


func get_turret_aim_point() -> Vector3:
	var pivot := get_node_or_null("SuspensionRig/TurretPivot") as Node3D
	if pivot != null:
		return pivot.global_position + pivot.global_basis.y * 0.28
	return get_aim_point()


func apply_damage(amount: float, attacker: TankController = null, zone: String = "hull") -> void:
	if not is_alive or amount <= 0.0:
		return
	if attacker != null and attacker != self and team_id > 0 and attacker.team_id == team_id:
		return
	# Tanki-style Repair Kit is interrupted by incoming damage.
	if _powerup_timers.has("repair_kit"):
		_powerup_timers.erase("repair_kit")
		powerup_changed.emit("repair_kit", 0.0)
	var zone_multiplier := 1.08 if zone == "turret" else 1.0
	var received := amount * armor_multiplier * handling.armor_factor * zone_multiplier
	current_health = maxf(current_health - received, 0.0)
	health_changed.emit(current_health, handling.maximum_health)
	if current_health <= 0.0:
		is_alive = false
		ai_throttle = 0.0
		ai_steering = 0.0
		var visuals := get_node_or_null("SuspensionRig/TankVisuals") as TankVisualAssembler
		if visuals != null:
			visuals.set_destroyed_visual(true)
		died.emit(self, attacker)


func reset_combat_state(new_transform: Transform3D = Transform3D.IDENTITY) -> void:
	is_alive = true
	current_health = handling.maximum_health
	damage_multiplier = 1.0
	armor_multiplier = 1.0
	speed_multiplier = 1.0
	_powerup_timers.clear()
	_burn_remaining = 0.0
	_burn_damage_per_second = 0.0
	_burn_attacker = null
	_burn_visual_heat = 0.0
	visible = true
	freeze = false
	collision_layer = 2
	collision_mask = 3
	_set_damage_hitboxes_enabled(true)
	var visuals := get_node_or_null("SuspensionRig/TankVisuals") as TankVisualAssembler
	if visuals != null:
		visuals.set_destroyed_visual(false)
		visuals.set_burning_visual(0.0)
		visuals.set_death_fade(0.0)
	if new_transform != Transform3D.IDENTITY:
		set_world_spawn(new_transform)
	health_changed.emit(current_health, handling.maximum_health)


func deactivate_for_respawn() -> void:
	visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
	_set_damage_hitboxes_enabled(false)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func _set_damage_hitboxes_enabled(enabled: bool) -> void:
	for node: Node in find_children("*", "TankDamageHitbox", true, false):
		var hitbox := node as TankDamageHitbox
		if hitbox != null:
			hitbox.collision_layer = 4 if enabled else 0


func activate_powerup(kind: String, duration: float = 20.0) -> void:
	var applied_duration := 5.0 if kind == "repair_kit" else duration
	_powerup_timers[kind] = applied_duration
	match kind:
		"double_damage":
			damage_multiplier = 2.0
		"double_armor":
			armor_multiplier = 0.5
		"speed_boost":
			speed_multiplier = 1.20
		"repair_kit":
			# The repair itself is applied progressively in _update_powerups.
			pass
	powerup_changed.emit(kind, applied_duration)


func _update_powerups(delta: float) -> void:
	for kind: String in _powerup_timers.keys():
		var remaining := maxf(float(_powerup_timers[kind]) - delta, 0.0)
		_powerup_timers[kind] = remaining
		if kind == "repair_kit" and remaining > 0.0 and is_alive:
			var previous_health := current_health
			current_health = minf(
				current_health + handling.maximum_health * delta / 5.0,
				handling.maximum_health
			)
			if not is_equal_approx(previous_health, current_health):
				health_changed.emit(current_health, handling.maximum_health)
		if remaining > 0.0:
			continue
		_powerup_timers.erase(kind)
		match kind:
			"double_damage":
				damage_multiplier = 1.0
			"double_armor":
				armor_multiplier = 1.0
			"speed_boost":
				speed_multiplier = 1.0
		powerup_changed.emit(kind, 0.0)


func get_active_powerups() -> Dictionary:
	return _powerup_timers.duplicate()


func apply_burning(
	damage_per_second: float,
	duration: float,
	attacker: TankController = null
) -> void:
	if not is_alive or damage_per_second <= 0.0 or duration <= 0.0:
		return
	if attacker != null and attacker != self and team_id > 0 and attacker.team_id == team_id:
		return
	_burn_damage_per_second = maxf(_burn_damage_per_second, damage_per_second)
	_burn_remaining = maxf(_burn_remaining, duration)
	_burn_attacker = attacker
	_burn_visual_heat = minf(_burn_visual_heat + 0.045, 1.0)


func _update_burning(delta: float) -> void:
	if _burn_remaining <= 0.0:
		return
	_burn_remaining = maxf(_burn_remaining - delta, 0.0)
	if is_alive:
		apply_damage(_burn_damage_per_second * delta, _burn_attacker)
	var visuals := get_node_or_null("SuspensionRig/TankVisuals") as TankVisualAssembler
	if visuals != null:
		var fade := clampf(_burn_remaining / 1.2, 0.0, 1.0)
		visuals.set_burning_visual(_burn_visual_heat * fade)
	if _burn_remaining <= 0.0 or not is_alive:
		_burn_damage_per_second = 0.0
		_burn_attacker = null
		_burn_visual_heat = 0.0
		if visuals != null:
			visuals.set_burning_visual(0.0)
