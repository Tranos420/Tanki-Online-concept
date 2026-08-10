class_name CombatBotController
extends Node

@export_enum("brawler", "flanker", "sniper", "escort", "convoy") var role: String = "brawler"
@export_range(5.0, 100.0, 1.0) var preferred_range: float = 24.0
@export_range(0.1, 2.0, 0.05) var aggression: float = 1.0

var waypoints: Array[Vector3] = []
var follow_target: TankController
var flank_sign: float = 1.0
var movement_locked: bool = false
var escort_order: String = "follow"
var defend_position: Vector3 = Vector3.ZERO
var escort_slot_side: float = 1.0
var _waypoint_index: int = 0
var _target: TankController
var _retarget_timer: float = 0.0
var _stuck_timer: float = 0.0
var _escape_timer: float = 0.0
var _escape_steering: float = 1.0
var _previous_position: Vector3

@onready var tank: TankController = get_parent() as TankController
@onready var turret: TurretController = tank.get_node_or_null("SuspensionRig/TurretPivot") as TurretController
@onready var weapon: HitscanWeapon = tank.get_node_or_null("SuspensionRig/TurretPivot/Weapon") as HitscanWeapon


func _ready() -> void:
	if tank == null:
		set_physics_process(false)
		return
	tank.player_control = false
	tank.controller_enabled = true
	if turret != null:
		turret.player_control = false
	if weapon != null:
		weapon.player_control = false
	_previous_position = tank.global_position


func _physics_process(delta: float) -> void:
	if tank == null or not tank.is_alive:
		_stop_controls()
		return
	_retarget_timer -= delta
	if _retarget_timer <= 0.0 or not is_instance_valid(_target) or not _target.is_alive:
		_target = _find_nearest_enemy()
		_retarget_timer = randf_range(1.15, 2.05)

	var movement_goal := _get_movement_goal()
	_drive_toward(movement_goal, delta)
	_update_combat()


func _find_nearest_enemy() -> TankController:
	var candidates: Array[TankController] = []
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var candidate := node as TankController
		if (
			candidate == null
			or candidate == tank
			or not candidate.is_alive
			or candidate.team_id == tank.team_id
		):
			continue
		candidates.append(candidate)
	if candidates.is_empty():
		return null
	candidates.sort_custom(func(a: TankController, b: TankController) -> bool:
		return tank.global_position.distance_squared_to(a.global_position) < (
			tank.global_position.distance_squared_to(b.global_position)
		)
	)
	# Choosing among nearby opponents prevents every free-for-all bot from
	# deterministically locking onto the player at the same time.
	return candidates[randi_range(0, mini(2, candidates.size() - 1))]


func _get_movement_goal() -> Vector3:
	if movement_locked:
		return tank.global_position
	if role == "convoy" and not waypoints.is_empty():
		var goal := waypoints[_waypoint_index]
		if tank.global_position.distance_to(goal) < 5.0 and _waypoint_index < waypoints.size() - 1:
			_waypoint_index += 1
			goal = waypoints[_waypoint_index]
		return goal
	if role == "escort" and is_instance_valid(follow_target):
		var anchor := follow_target.global_position
		var formation_goal := (
			anchor
			+ follow_target.global_basis.z * 7.0
			+ follow_target.global_basis.x * escort_slot_side * 5.0
		)
		var formation_distance := tank.global_position.distance_to(formation_goal)
		if escort_order == "attack" and is_instance_valid(_target):
			if anchor.distance_to(_target.global_position) < 40.0:
				return _target.global_position
			return formation_goal
		if escort_order == "defend":
			if (
				is_instance_valid(_target)
				and anchor.distance_to(_target.global_position) < 24.0
			):
				return _target.global_position
			return formation_goal
		# FOLLOW is a strict player leash. Allies may shoot a threat already on top
		# of the formation, but they never leave the player to chase across the map.
		if formation_distance > 6.0:
			return formation_goal
		if is_instance_valid(_target) and anchor.distance_to(_target.global_position) < 12.0:
			return _target.global_position
		return formation_goal
	if not is_instance_valid(_target):
		return tank.global_position
	var to_target := _target.global_position - tank.global_position
	to_target.y = 0.0
	var target_direction := (
		to_target.normalized() if to_target.length_squared() > 0.01 else -tank.global_basis.z
	)
	var orbit_direction := Vector3(-target_direction.z, 0.0, target_direction.x)
	if role == "flanker":
		return (
			_target.global_position
			- target_direction * maxf(preferred_range * 0.72, 9.0)
			+ orbit_direction * flank_sign * 9.0
		)
	if role == "brawler":
		var stable_sign := -1.0 if tank.get_instance_id() % 2 == 0 else 1.0
		return (
			_target.global_position
			- target_direction * maxf(preferred_range * 0.58, 8.5)
			+ orbit_direction * stable_sign * 4.5
		)
	return _target.global_position


func set_waypoints(new_waypoints: Array[Vector3]) -> void:
	waypoints = new_waypoints
	_waypoint_index = 0
	movement_locked = false


func set_movement_locked(locked: bool) -> void:
	movement_locked = locked
	if locked:
		tank.ai_throttle = 0.0
		tank.ai_steering = 0.0


func set_escort_order(order_name: String) -> void:
	escort_order = order_name
	if order_name == "defend":
		defend_position = tank.global_position


func _drive_toward(goal: Vector3, delta: float) -> void:
	var distance_moved := tank.global_position.distance_to(_previous_position)
	_previous_position = tank.global_position
	if absf(tank.ai_throttle) > 0.38 and distance_moved < 0.018:
		_stuck_timer += delta
	else:
		_stuck_timer = maxf(_stuck_timer - delta * 1.8, 0.0)
	if _stuck_timer > 0.85 and _escape_timer <= 0.0:
		_escape_timer = 0.82
		_escape_steering = -1.0 if randf() < 0.5 else 1.0
		_stuck_timer = 0.0
	if _escape_timer > 0.0:
		_escape_timer -= delta
		tank.ai_throttle = -0.72
		tank.ai_steering = _escape_steering
		return

	var offset := goal - tank.global_position
	offset.y = 0.0
	if offset.length_squared() < 2.0:
		tank.ai_throttle = 0.0
		tank.ai_steering = 0.0
		return
	var desired_direction := offset.normalized()
	var avoidance := _get_tank_avoidance()
	if avoidance.length_squared() > 0.001:
		var avoidance_weight := 0.18 if role == "convoy" else 1.10
		desired_direction = (desired_direction + avoidance * avoidance_weight).normalized()
	var local := tank.global_basis.inverse() * desired_direction
	var angle := atan2(local.x, -local.z)
	tank.ai_steering = clampf(angle / 0.72, -1.0, 1.0)
	var distance := offset.length()
	var throttle := 1.0
	if absf(angle) > 1.35:
		throttle = 0.15
	elif absf(angle) > 0.75:
		throttle = 0.50
	if role == "sniper" and is_instance_valid(_target):
		if distance < preferred_range * 0.72:
			throttle = -0.65
		elif distance < preferred_range * 1.15:
			throttle = 0.0
	if role == "escort" and is_instance_valid(follow_target) and distance < 8.0:
		throttle = 0.25
	tank.ai_throttle = throttle


func force_route_recovery() -> void:
	if tank == null or waypoints.is_empty() or movement_locked:
		return
	var goal := waypoints[mini(_waypoint_index, waypoints.size() - 1)]
	var direction := goal - tank.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		return
	direction = direction.normalized()
	var recovered_transform := tank.global_transform
	# A small authored nudge is used only after more than three seconds with no
	# route progress. It breaks tank-on-tank deadlocks without teleporting past
	# an objective or changing the active waypoint.
	recovered_transform.origin += direction * (3.4 if role == "convoy" else 2.2)
	recovered_transform.origin.y = maxf(recovered_transform.origin.y, 0.15)
	tank.set_world_spawn(recovered_transform)
	_previous_position = tank.global_position
	_stuck_timer = 0.0
	_escape_timer = 0.0


func _get_tank_avoidance() -> Vector3:
	var separation := Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var other := node as TankController
		if other == null or other == tank or not other.is_alive:
			continue
		var away := tank.global_position - other.global_position
		away.y = 0.0
		var distance := away.length()
		if distance <= 0.01 or distance >= 7.0:
			continue
		separation += away.normalized() * (1.0 - distance / 7.0)
	return separation.normalized() if separation.length_squared() > 0.001 else Vector3.ZERO


func _update_combat() -> void:
	if turret == null or weapon == null or not is_instance_valid(_target):
		if weapon != null:
			weapon.set_external_trigger(false)
		if turret != null:
			turret.set_ai_aim(Vector3.ZERO, false)
		return
	var aim_point := _target.get_turret_aim_point()
	turret.set_ai_aim(aim_point, true)
	var muzzle := weapon.muzzle_point
	if muzzle == null:
		weapon.set_external_trigger(false)
		return
	var direction := (aim_point - muzzle.global_position).normalized()
	var forward := -muzzle.global_basis.z.normalized()
	var aligned := rad_to_deg(forward.angle_to(direction)) <= 10.0
	var in_range := muzzle.global_position.distance_to(aim_point) <= weapon.profile.range_m * 0.96
	var ready_to_press := weapon.cooldown_remaining <= 0.0 and not weapon._charging
	weapon.set_external_trigger(aligned and in_range and (ready_to_press or not weapon.profile.requires_charge))


func _stop_controls() -> void:
	if tank != null:
		tank.ai_throttle = 0.0
		tank.ai_steering = 0.0
	if weapon != null:
		weapon.set_external_trigger(false)
	if turret != null:
		turret.set_ai_aim(Vector3.ZERO, false)
