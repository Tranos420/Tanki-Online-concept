class_name CombatBotController
extends Node

@export_enum("brawler", "flanker", "sniper", "escort", "convoy") var role: String = "brawler"
@export_enum("adaptive", "aggressive", "cautious", "patient", "trickster") var personality: String = "adaptive"
@export_range(5.0, 100.0, 1.0) var preferred_range: float = 24.0
@export_range(0.1, 2.0, 0.05) var aggression: float = 1.0
@export_range(0.0, 160.0, 1.0) var detection_range_m: float = 0.0
@export_range(0.45, 1.0, 0.01) var marksmanship: float = 0.82

var waypoints: Array[Vector3] = []
var follow_target: TankController
var flank_sign: float = 1.0
var movement_locked: bool = false
var escort_order: String = "follow"
var defend_position: Vector3 = Vector3.ZERO
var escort_slot_side: float = 1.0
var guard_scan_enabled: bool = false
var objective_assignment: String = ""
var objective_position: Vector3 = Vector3.ZERO
var objective_target: TankController
var _waypoint_index: int = 0
var _target: TankController
var _retarget_timer: float = 0.0
var _target_lock_remaining: float = 0.0
var _stuck_timer: float = 0.0
var _escape_timer: float = 0.0
var _escape_turn_timer: float = 0.0
var _escape_steering: float = 1.0
var _previous_position: Vector3
var _temporary_goal_active: bool = false
var _temporary_goal: Vector3 = Vector3.ZERO
var _aim_error: Vector3 = Vector3.ZERO
var _aim_error_timer: float = 0.0
var _guard_scan_phase: float = 0.0
var _patrol_anchor: Vector3 = Vector3.ZERO
var _patrol_goal: Vector3 = Vector3.ZERO
var _patrol_change_remaining: float = 0.0
var _alert_remaining: float = 0.0
var _navigation_refresh_remaining: float = 0.0
var _cached_tank_avoidance: Vector3 = Vector3.ZERO
var _cached_wall_avoidance: Vector3 = Vector3.ZERO
var _evasion_remaining: float = 0.0
var _evasion_sign: float = 1.0
var _supply_target: PowerupPickup
var _supply_decision_remaining: float = 0.0
var _tactical_state: String = "pressure"
var _tactical_state_remaining: float = 0.0
var _reaction_remaining: float = 0.0
var _cover_goal: Vector3 = Vector3.ZERO
var _cover_goal_valid: bool = false
var _retreat_health_threshold: float = 0.24
var _mobility_bias: float = 0.80
var _circle_bias: float = 0.34
var _hold_bias: float = 0.24
var _target_visible: bool = false
var _target_visibility_refresh_remaining: float = 0.0
var _last_seen_target_position: Vector3 = Vector3.ZERO
var _last_seen_target_velocity: Vector3 = Vector3.ZERO
var _target_hidden_seconds: float = 99.0
var _railgun_prediction_point: Vector3 = Vector3.ZERO
var _railgun_prediction_valid: bool = false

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
		if not weapon.fired.is_connected(_on_weapon_fired):
			weapon.fired.connect(_on_weapon_fired)
	_configure_personality()
	if detection_range_m <= 0.0:
		var role_range := float({
			"sniper": 118.0,
			"flanker": 82.0,
			"brawler": 72.0,
			"escort": 90.0,
			"convoy": 84.0,
		}.get(role, 78.0))
		# Each crew has different eyesight and confidence. Some snipers notice a
		# distant tank; another bot may not react until it is much closer.
		detection_range_m = role_range * randf_range(0.84, 1.18)
	marksmanship = clampf(marksmanship + randf_range(-0.14, 0.12), 0.56, 0.96)
	_guard_scan_phase = randf_range(0.0, TAU)
	_previous_position = tank.global_position
	_patrol_anchor = tank.global_position
	_patrol_goal = _patrol_anchor
	if not tank.damaged.is_connected(_on_tank_damaged):
		tank.damaged.connect(_on_tank_damaged)


func _configure_personality() -> void:
	# Personalities change decision weights, not basic competence. Every bot still
	# aims, fires and reacts; the variation is whether it holds, pressures, circles
	# or disengages. Small per-spawn noise prevents two equal profiles feeling cloned.
	match personality:
		"aggressive":
			aggression *= 1.10
			_retreat_health_threshold = 0.18
			_mobility_bias = 0.96
			_circle_bias = 0.36
			_hold_bias = 0.10
		"cautious":
			aggression *= 0.94
			_retreat_health_threshold = 0.34
			_mobility_bias = 0.68
			_circle_bias = 0.22
			_hold_bias = 0.34
			marksmanship += 0.035
		"patient":
			_retreat_health_threshold = 0.27
			_mobility_bias = 0.58
			_circle_bias = 0.12
			_hold_bias = 0.58
			marksmanship += 0.055
		"trickster":
			aggression *= 1.03
			_retreat_health_threshold = 0.25
			_mobility_bias = 0.88
			_circle_bias = 0.66
			_hold_bias = 0.08
		_:
			_retreat_health_threshold = 0.24
			_mobility_bias = 0.80
			_circle_bias = 0.34
			_hold_bias = 0.24
	_mobility_bias = clampf(_mobility_bias + randf_range(-0.055, 0.055), 0.48, 1.0)
	_circle_bias = clampf(_circle_bias + randf_range(-0.06, 0.06), 0.05, 0.78)
	marksmanship = clampf(marksmanship, 0.56, 0.97)


func _physics_process(delta: float) -> void:
	if tank == null or not tank.is_alive:
		_stop_controls()
		return
	_retarget_timer -= delta
	_target_lock_remaining = maxf(_target_lock_remaining - delta, 0.0)
	_aim_error_timer = maxf(_aim_error_timer - delta, 0.0)
	_alert_remaining = maxf(_alert_remaining - delta, 0.0)
	_evasion_remaining = maxf(_evasion_remaining - delta, 0.0)
	_tactical_state_remaining = maxf(_tactical_state_remaining - delta, 0.0)
	_reaction_remaining = maxf(_reaction_remaining - delta, 0.0)
	_patrol_change_remaining = maxf(_patrol_change_remaining - delta, 0.0)
	_guard_scan_phase = fposmod(_guard_scan_phase + delta * 0.72, TAU)
	_update_supply_decision(delta)
	_update_tactical_state()
	if (
		not is_instance_valid(_target)
		or not _target.is_alive
		or (
			tank.global_position.distance_to(_target.global_position) > detection_range_m * 1.16
			and _alert_remaining <= 0.0
		)
	):
		_target = null
		if _retarget_timer <= 0.0:
			_acquire_target(false)
	elif _retarget_timer <= 0.0:
		_retarget_timer = randf_range(2.4, 3.4) / maxf(aggression, 0.25)
		# Bots commit to a target. After the lock expires there is only a 12%
		# decision chance to switch, so they no longer spray the player for two
		# seconds and immediately rotate to somebody else.
		if _target_lock_remaining <= 0.0 and randf() < 0.12:
			_acquire_target(true)
	_update_target_memory(delta)

	var movement_goal := _get_movement_goal()
	_drive_toward(movement_goal, delta)
	_update_combat(delta)


func _acquire_target(exclude_current: bool) -> void:
	var previous_target := _target
	var next_target := _find_nearest_enemy(_target if exclude_current else null)
	_target = next_target
	if _target != null:
		_target_lock_remaining = randf_range(7.0, 11.0) * aggression
		if _target != previous_target:
			_reaction_remaining = _get_reaction_delay()
			_cover_goal_valid = false
	else:
		_target_lock_remaining = 0.0
	_retarget_timer = randf_range(2.4, 3.4) / maxf(aggression, 0.25)


func _find_nearest_enemy(excluded: TankController = null) -> TankController:
	var candidates: Array[TankController] = []
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var candidate := node as TankController
		if (
			candidate == null
			or candidate == tank
			or candidate == excluded
			or not candidate.is_alive
			or candidate.spawn_protection_remaining > 0.0
			or candidate.team_id == tank.team_id
			or not _target_is_detectable(candidate)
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
	# Usually engage the closest valid tank. A small second-place chance keeps
	# free-for-all matches varied without causing constant target hopping.
	if candidates.size() > 1 and randf() < 0.18:
		return candidates[1]
	return candidates[0]


func _target_is_detectable(candidate: TankController) -> bool:
	if candidate == null or tank == null:
		return false
	var distance := tank.global_position.distance_to(candidate.global_position)
	if distance > detection_range_m:
		return false
	return _ray_reaches_tank(
		tank.global_position + Vector3.UP * 1.25,
		candidate.get_aim_point(),
		candidate
	)


func _update_target_memory(delta: float) -> void:
	_railgun_prediction_valid = false
	if not is_instance_valid(_target) or not _target.is_alive:
		_target_visible = false
		_target_hidden_seconds = 99.0
		return
	_target_visibility_refresh_remaining -= delta
	if _target_visibility_refresh_remaining > 0.0:
		_target_hidden_seconds += delta if not _target_visible else 0.0
		return
	_target_visibility_refresh_remaining = randf_range(0.075, 0.115)
	_target_visible = _has_line_to_tank(_target)
	if _target_visible:
		_last_seen_target_position = _target.global_position
		_last_seen_target_velocity = _target.linear_velocity
		_target_hidden_seconds = 0.0
	else:
		_target_hidden_seconds += _target_visibility_refresh_remaining
		if _is_railgun_weapon() and _target_hidden_seconds <= 2.6:
			_railgun_prediction_valid = _find_railgun_exit_prediction()


func _has_line_to_tank(candidate: TankController) -> bool:
	if tank == null or candidate == null:
		return false
	return _ray_reaches_tank(
		tank.global_position + Vector3.UP * 1.18,
		candidate.get_turret_aim_point(),
		candidate
	)


func _ray_reaches_tank(
	origin: Vector3,
	destination: Vector3,
	candidate: TankController
) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin, destination, 5)
	var exclusions: Array[RID] = [tank.get_rid()]
	for node: Node in tank.find_children("*", "TankDamageHitbox", true, false):
		var own_hitbox := node as CollisionObject3D
		if own_hitbox != null:
			exclusions.append(own_hitbox.get_rid())
	query.exclude = exclusions
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := tank.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider := hit["collider"] as CollisionObject3D
	return (
		collider == candidate
		or (
			collider != null
			and collider.has_method("get_tank_body")
			and collider.call("get_tank_body") == candidate
		)
	)


func _find_railgun_exit_prediction() -> bool:
	if tank == null or weapon == null or weapon.muzzle_point == null:
		return false
	var planar_velocity := _last_seen_target_velocity.slide(Vector3.UP)
	if planar_velocity.length() < 0.75:
		return false
	var origin := weapon.muzzle_point.global_position
	var space := tank.get_world_3d().direct_space_state
	for sample_index in range(1, 7):
		var look_ahead := 0.28 + float(sample_index) * 0.24
		var candidate := (
			_last_seen_target_position
			+ planar_velocity * look_ahead
			+ Vector3.UP * tank.handling.aim_target_height * 0.72
		)
		var query := PhysicsRayQueryParameters3D.create(origin, candidate, 1)
		query.exclude = [tank.get_rid()]
		if space.intersect_ray(query).is_empty():
			_railgun_prediction_point = candidate
			return true
	return false


func _is_railgun_weapon() -> bool:
	return weapon != null and weapon.profile != null and weapon.profile.requires_charge


func _is_thunder_weapon() -> bool:
	return (
		weapon != null
		and weapon.profile != null
		and weapon.profile.splash_radius_m > 0.0
		and not weapon.profile.continuous_fire
	)


func _is_twins_weapon() -> bool:
	return (
		weapon != null
		and weapon.profile != null
		and weapon.profile.shot_kind == WeaponProfile.ShotKind.PROJECTILE
	)


func _get_movement_goal() -> Vector3:
	if _temporary_goal_active:
		if tank.global_position.distance_to(_temporary_goal) > 1.6:
			return _temporary_goal
		_temporary_goal_active = false
	if movement_locked:
		return tank.global_position
	if is_instance_valid(_supply_target) and not _supply_target._collected:
		return _supply_target.global_position
	if not objective_assignment.is_empty():
		var objective_goal := objective_position
		if is_instance_valid(objective_target):
			objective_goal = objective_target.global_position
		match objective_assignment:
			"carrier":
				return objective_goal
			"escort_carrier":
				if is_instance_valid(objective_target):
					var escort_side := -1.0 if tank.get_instance_id() % 2 == 0 else 1.0
					return (
						objective_target.global_position
						+ objective_target.global_basis.x * escort_side * 6.0
						+ objective_target.global_basis.z * 4.5
					)
				return objective_position
			"return":
				if (
					is_instance_valid(_target)
					and tank.global_position.distance_to(_target.global_position) <= 10.0
				):
					return _combat_movement_goal()
				return objective_goal
			"defend":
				if is_instance_valid(_target) and _target.global_position.distance_to(objective_goal) < 38.0:
					return _target.global_position
				return objective_goal
			"attack", "capture":
				if (
					is_instance_valid(_target)
					and tank.global_position.distance_to(_target.global_position) < preferred_range * 0.92
				):
					return _combat_movement_goal()
				return objective_goal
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
		return _get_patrol_goal()
	return _combat_movement_goal()


func _combat_movement_goal() -> Vector3:
	var remembered_target := _target.global_position
	if not _target_visible and _last_seen_target_position.length_squared() > 0.01:
		remembered_target = _last_seen_target_position
	var to_target := remembered_target - tank.global_position
	to_target.y = 0.0
	var target_direction := (
		to_target.normalized() if to_target.length_squared() > 0.01 else -tank.global_basis.z
	)
	var orbit_direction := Vector3(-target_direction.z, 0.0, target_direction.x)
	# A bot that is hit does not keep driving along the same firing lane. It makes
	# one readable lateral dodge, then resumes its role instead of wandering.
	if _evasion_remaining > 0.0:
		return (
			tank.global_position
			+ orbit_direction * _evasion_sign * 8.0
			- target_direction * 1.5
		)
	# Damaged crews disengage briefly toward cover while keeping the turret on
	# target. This is a tactical retreat, not an AFK state.
	var health_ratio := tank.current_health / maxf(tank.handling.maximum_health, 1.0)
	if health_ratio < _retreat_health_threshold and role != "convoy":
		if not _cover_goal_valid:
			_cover_goal_valid = _find_cover_goal()
		if _cover_goal_valid:
			if tank.global_position.distance_to(_cover_goal) <= 3.8:
				return tank.global_position
			return _cover_goal
		return tank.global_position - target_direction * 9.0 + orbit_direction * flank_sign * 4.0
	# Thunder always keeps shooting at close range, even though its own splash can
	# hurt the gunner. Movement and trigger are independent: it fires while backing
	# out of the blast radius instead of entering a no-fire panic state.
	if _is_thunder_weapon():
		var thunder_safe_range := maxf(weapon.profile.splash_radius_m * 1.10, 8.0)
		if to_target.length() < thunder_safe_range:
			return tank.global_position - target_direction * 10.0 + orbit_direction * flank_sign * 3.5
	if weapon != null and weapon.profile != null and weapon.profile.continuous_fire:
		return remembered_target - target_direction * maxf(preferred_range * 0.45, 6.5)
	if _is_twins_weapon():
		return (
			remembered_target
			- target_direction * maxf(preferred_range * 0.64, 9.0)
			+ orbit_direction * flank_sign * (9.5 if personality != "patient" else 5.0)
		)
	if _is_railgun_weapon():
		if personality == "patient" and _target_visible and to_target.length() >= preferred_range * 0.72:
			return tank.global_position
		if personality == "trickster":
			return remembered_target - target_direction * preferred_range * 0.82 + orbit_direction * flank_sign * 10.0
		if personality == "cautious" and to_target.length() < preferred_range * 0.90:
			return tank.global_position - target_direction * 10.0 + orbit_direction * flank_sign * 3.5
	if _weapon_prefers_medium_range():
		if to_target.length() < preferred_range * 0.72:
			return tank.global_position - target_direction * 9.0 + orbit_direction * flank_sign * 4.0
		return remembered_target - target_direction * maxf(preferred_range * 0.82, 15.0)
	if _tactical_state == "hold":
		return tank.global_position
	if _tactical_state == "reposition":
		return tank.global_position - target_direction * 8.0 + orbit_direction * flank_sign * 10.0
	if _tactical_state == "circle":
		return (
			remembered_target
			- target_direction * maxf(preferred_range * 0.72, 8.0)
			+ orbit_direction * flank_sign * 9.5
		)
	if _tactical_state == "pressure":
		return remembered_target - target_direction * maxf(preferred_range * 0.48, 7.0)
	if role == "flanker":
		return (
			remembered_target
			- target_direction * maxf(preferred_range * 0.72, 9.0)
			+ orbit_direction * flank_sign * 9.0
		)
	if role == "brawler":
		var stable_sign := -1.0 if tank.get_instance_id() % 2 == 0 else 1.0
		return (
			remembered_target
			- target_direction * maxf(preferred_range * 0.58, 8.5)
			+ orbit_direction * stable_sign * 4.5
		)
	return remembered_target


func _update_tactical_state() -> void:
	if _tactical_state_remaining > 0.0 or not is_instance_valid(_target):
		return
	var health_ratio := tank.current_health / maxf(tank.handling.maximum_health, 1.0)
	var distance := tank.global_position.distance_to(_target.global_position)
	if health_ratio < _retreat_health_threshold:
		_tactical_state = "reposition"
		_cover_goal_valid = _find_cover_goal()
	elif _is_thunder_weapon() and distance < maxf(weapon.profile.splash_radius_m * 1.08, 8.0):
		_tactical_state = "reposition"
	elif role == "sniper" and distance < preferred_range * (0.82 if personality == "cautious" else 0.68):
		_tactical_state = "reposition"
	elif personality == "patient" and randf() < _hold_bias:
		_tactical_state = "hold"
	elif role == "flanker" or distance < preferred_range * 0.62 or randf() < _circle_bias:
		_tactical_state = "circle"
	else:
		_tactical_state = "pressure"
	_tactical_state_remaining = randf_range(2.8, 4.8)


func _update_supply_decision(delta: float) -> void:
	_supply_decision_remaining -= delta
	if is_instance_valid(_supply_target):
		if _supply_target._collected or tank.global_position.distance_to(_supply_target.global_position) > 58.0:
			_supply_target = null
	if _supply_decision_remaining > 0.0:
		return
	_supply_decision_remaining = randf_range(1.45, 2.65)
	var health_ratio := tank.current_health / maxf(tank.handling.maximum_health, 1.0)
	var urgent_repair := health_ratio < 0.42
	# Bots deliberately do not chase every box. They compare combat pressure,
	# distance, current effects and role, then keep fighting while driving there.
	var seek_chance := 0.32
	if personality == "cautious":
		seek_chance = 0.43
	elif personality == "aggressive":
		seek_chance = 0.22
	elif personality == "patient":
		seek_chance = 0.27
	if objective_assignment == "carrier" and not urgent_repair:
		seek_chance *= 0.25
	if not urgent_repair and randf() > seek_chance:
		_supply_target = null
		return
	var active := tank.get_active_powerups()
	var best: PowerupPickup
	var best_utility := 0.76
	for node: Node in get_tree().get_nodes_in_group(&"supply_pickups"):
		var pickup := node as PowerupPickup
		if pickup == null or pickup._collected or pickup.kind == "gold_box":
			continue
		var distance := tank.global_position.distance_to(pickup.global_position)
		if distance > 52.0:
			continue
		var utility := float({
			"repair_kit": (1.0 - health_ratio) * 3.4,
			"double_armor": 1.15 if not active.has("double_armor") else 0.18,
			"double_damage": 1.02 if not active.has("double_damage") else 0.16,
			"speed_boost": 0.78 if not active.has("speed_boost") else 0.12,
		}.get(pickup.kind, 0.0))
		utility -= distance / 58.0
		if is_instance_valid(_target) and tank.global_position.distance_to(_target.global_position) < 18.0:
			utility -= 0.48 if pickup.kind != "repair_kit" else 0.08
		utility -= _estimate_supply_path_risk(pickup)
		if role == "sniper" and pickup.kind == "speed_boost":
			utility -= 0.18
		utility += randf_range(-0.12, 0.12)
		if utility > best_utility:
			best_utility = utility
			best = pickup
	_supply_target = best


func _estimate_supply_path_risk(pickup: PowerupPickup) -> float:
	if tank == null or pickup == null:
		return 1.0
	var origin := tank.global_position + Vector3.UP * 0.9
	var destination := pickup.global_position + Vector3.UP * 0.9
	var query := PhysicsRayQueryParameters3D.create(origin, destination, 1)
	query.exclude = [tank.get_rid()]
	var blocked := not tank.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	var risk := 0.42 if blocked else 0.0
	if is_instance_valid(_target):
		var bot_distance := tank.global_position.distance_to(pickup.global_position)
		var enemy_distance := _target.global_position.distance_to(pickup.global_position)
		if enemy_distance + 4.0 < bot_distance:
			risk += 0.38
		if _target.global_position.distance_to(tank.global_position) < 12.0:
			risk += 0.24
	return risk


func set_objective_assignment(
	assignment: String,
	position_value: Vector3,
	follow: TankController = null
) -> void:
	objective_assignment = assignment
	objective_position = position_value
	objective_target = follow


func clear_objective_assignment() -> void:
	objective_assignment = ""
	objective_target = null


func _get_patrol_goal() -> Vector3:
	if movement_locked or guard_scan_enabled:
		return tank.global_position
	# Respawns and authored route-recovery moves establish a new local patrol
	# area; otherwise an idle bot may try to drive across the whole map to its
	# original spawn instead of guarding the current sector.
	if tank.global_position.distance_to(_patrol_anchor) > 46.0:
		_patrol_anchor = tank.global_position
		_patrol_goal = _patrol_anchor
		_patrol_change_remaining = 0.0
	var reached := tank.global_position.distance_to(_patrol_goal) < 3.5
	if reached or _patrol_change_remaining <= 0.0:
		_patrol_change_remaining = randf_range(4.5, 8.0)
		var radius := 8.0 if role == "sniper" else 13.0
		var angle := randf_range(0.0, TAU)
		_patrol_goal = _patrol_anchor + Vector3(cos(angle), 0.0, sin(angle)) * (
			randf_range(radius * 0.45, radius)
		)
	return _patrol_goal


func set_waypoints(new_waypoints: Array[Vector3]) -> void:
	waypoints = new_waypoints
	_waypoint_index = 0
	movement_locked = false


func set_movement_locked(locked: bool) -> void:
	movement_locked = locked
	if locked and not _temporary_goal_active:
		tank.ai_throttle = 0.0
		tank.ai_steering = 0.0


func set_temporary_goal(goal: Vector3) -> void:
	_temporary_goal = goal
	_temporary_goal_active = true


func clear_temporary_goal() -> void:
	_temporary_goal_active = false


func set_escort_order(order_name: String) -> void:
	escort_order = order_name
	if order_name == "defend":
		defend_position = tank.global_position


func set_guard_mode(enabled: bool) -> void:
	guard_scan_enabled = enabled
	if enabled and weapon != null:
		weapon.set_external_trigger(false)


func _drive_toward(goal: Vector3, delta: float) -> void:
	var distance_moved := tank.global_position.distance_to(_previous_position)
	_previous_position = tank.global_position
	if absf(tank.ai_throttle) > 0.38 and distance_moved < 0.018:
		_stuck_timer += delta
	else:
		_stuck_timer = maxf(_stuck_timer - delta * 1.8, 0.0)
	if _stuck_timer > 0.85 and _escape_timer <= 0.0:
		_escape_timer = randf_range(0.55, 0.78)
		_escape_turn_timer = randf_range(0.48, 0.72)
		_escape_steering = -1.0 if randf() < 0.5 else 1.0
		_stuck_timer = 0.0
	if _escape_timer > 0.0:
		_escape_timer -= delta
		tank.ai_throttle = -0.72
		tank.ai_steering = _escape_steering
		return
	if _escape_turn_timer > 0.0:
		_escape_turn_timer -= delta
		tank.ai_throttle = 0.46
		tank.ai_steering = _escape_steering
		return

	var offset := goal - tank.global_position
	offset.y = 0.0
	if offset.length_squared() < 2.0:
		tank.ai_throttle = 0.0
		tank.ai_steering = 0.0
		return
	var desired_direction := offset.normalized()
	_navigation_refresh_remaining -= delta
	if _navigation_refresh_remaining <= 0.0:
		_navigation_refresh_remaining = randf_range(0.085, 0.125)
		_cached_tank_avoidance = _get_tank_avoidance()
		_cached_wall_avoidance = _get_static_obstacle_avoidance(desired_direction)
	if _cached_tank_avoidance.length_squared() > 0.001:
		var avoidance_weight := 0.18 if role == "convoy" else 1.10
		desired_direction = (
			desired_direction + _cached_tank_avoidance * avoidance_weight
		).normalized()
	if _cached_wall_avoidance.length_squared() > 0.001:
		var wall_weight := 1.45 if role != "convoy" else 0.92
		desired_direction = (
			desired_direction + _cached_wall_avoidance * wall_weight
		).normalized()
	var local := tank.global_basis.inverse() * desired_direction
	var angle := atan2(local.x, -local.z)
	tank.ai_steering = clampf(angle / 0.72, -1.0, 1.0)
	var throttle := 1.0
	if absf(angle) > 1.35:
		throttle = 0.15
	elif absf(angle) > 0.75:
		throttle = 0.50
	if role == "sniper" and is_instance_valid(_target):
		var combat_distance := tank.global_position.distance_to(_target.global_position)
		if combat_distance < preferred_range * 0.68:
			throttle = -0.65
		elif (
			_target_visible
			and combat_distance < preferred_range * 1.15
			and personality in ["patient", "cautious"]
		):
			throttle = 0.0
	if role == "escort" and is_instance_valid(follow_target) and offset.length() < 8.0:
		throttle = 0.25
	if role == "convoy":
		throttle = minf(throttle, 0.46)
	elif is_instance_valid(_target):
		var throttle_limit := _mobility_bias
		if weapon != null and weapon.profile != null:
			if weapon.profile.continuous_fire or _is_twins_weapon():
				throttle_limit = maxf(throttle_limit, 0.84)
			elif _is_railgun_weapon() and personality != "aggressive":
				throttle_limit = minf(throttle_limit, 0.64)
		throttle = clampf(throttle, -throttle_limit, throttle_limit)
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
	_escape_turn_timer = 0.0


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


func _get_static_obstacle_avoidance(desired_direction: Vector3) -> Vector3:
	# Three authored feelers let bots recognise map geometry before their nose is
	# already pressed into it. The returned vector follows the open wall tangent,
	# so Deathmatch cover is navigated instead of solved by random reversing.
	if tank == null or desired_direction.length_squared() < 0.001:
		return Vector3.ZERO
	var origin := tank.global_position + Vector3.UP * 0.72
	var space := tank.get_world_3d().direct_space_state
	var result := Vector3.ZERO
	for angle_degrees in [0.0, -34.0, 34.0]:
		var feeler_direction := (
			Basis(Vector3.UP, deg_to_rad(angle_degrees)) * desired_direction
		).normalized()
		var length := 8.5 if is_zero_approx(angle_degrees) else 6.2
		var query := PhysicsRayQueryParameters3D.create(
			origin, origin + feeler_direction * length, 1
		)
		query.exclude = [tank.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit["normal"]
		normal.y = 0.0
		if normal.length_squared() < 0.001:
			continue
		normal = normal.normalized()
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		if tangent.dot(desired_direction) < 0.0:
			tangent = -tangent
		var hit_distance := origin.distance_to(hit["position"])
		var urgency := 1.0 - clampf(hit_distance / length, 0.0, 1.0)
		var centre_weight := 1.55 if is_zero_approx(angle_degrees) else 0.62
		result += (tangent + normal * 0.32) * urgency * centre_weight
	return result.normalized() if result.length_squared() > 0.001 else Vector3.ZERO


func _update_combat(_delta: float) -> void:
	if (
		turret == null
		or weapon == null
		or not is_instance_valid(_target)
		or not _target.is_alive
		or _target.spawn_protection_remaining > 0.0
	):
		if weapon != null:
			weapon.set_external_trigger(false)
		if guard_scan_enabled:
			_update_guard_scan()
		elif turret != null:
			turret.set_ai_aim(Vector3.ZERO, false)
		return
	var using_railgun_prediction := (
		_is_railgun_weapon() and not _target_visible and _railgun_prediction_valid
	)
	var aim_point := (
		_railgun_prediction_point
		if using_railgun_prediction
		else _target.get_turret_aim_point()
	)
	var target_distance := tank.global_position.distance_to(_target.global_position)
	if not _target_visible and not using_railgun_prediction:
		aim_point = _last_seen_target_position + Vector3.UP * tank.handling.aim_target_height * 0.72
	elif weapon.profile.continuous_fire:
		aim_point = _target.get_aim_point()
	elif weapon.profile.splash_radius_m > 0.0:
		# Thunder crews deliberately aim low enough for a useful ground/wall splash,
		# while still retaining a direct-hit line on a moving hull.
		aim_point = _target.global_position + Vector3.UP * 0.72
	# Lead moving tanks instead of aiming only at their old position. Projectile
	# weapons receive a conservative travel-time lead; hitscan bots use a tiny
	# reaction lead so they stay believable rather than clairvoyant.
	var lead_seconds := 0.08
	if using_railgun_prediction:
		lead_seconds = 0.0
	elif weapon.profile.shot_kind == WeaponProfile.ShotKind.PROJECTILE:
		var projectile_lead_scale := 0.30 if weapon.profile.splash_radius_m > 0.0 else 0.48
		lead_seconds = clampf(
			target_distance / maxf(weapon.profile.projectile_speed, 1.0) * projectile_lead_scale,
			0.08,
			0.62
		)
	elif weapon.profile.requires_charge:
		lead_seconds = 0.14
	if _target_visible:
		aim_point += _target.linear_velocity * lead_seconds * lerpf(0.58, 0.92, marksmanship)
	var distance_ratio := clampf(target_distance / maxf(detection_range_m, 1.0), 0.0, 1.0)
	if _aim_error_timer <= 0.0:
		_aim_error_timer = randf_range(0.58, 1.05)
		var long_range_factor := clampf((distance_ratio - 0.48) / 0.52, 0.0, 1.0)
		var error_radius := long_range_factor * lerpf(1.35, 0.34, marksmanship)
		if using_railgun_prediction:
			error_radius *= 0.46
		var target_direction := (aim_point - tank.global_position).normalized()
		var target_right := Vector3.UP.cross(target_direction).normalized()
		_aim_error = (
			target_right * randf_range(-error_radius, error_radius)
			+ Vector3.UP * randf_range(-error_radius * 0.46, error_radius * 0.46)
		)
	aim_point += _aim_error
	turret.set_ai_aim(aim_point, true)
	var muzzle := weapon.muzzle_point
	if muzzle == null:
		weapon.set_external_trigger(false)
		return
	var direction := (aim_point - muzzle.global_position).normalized()
	var forward := -muzzle.global_basis.z.normalized()
	var aim_tolerance := lerpf(8.0, 12.0, clampf((aggression - 0.8) / 0.5, 0.0, 1.0))
	if weapon.profile.requires_charge:
		aim_tolerance = minf(aim_tolerance, 6.5)
	elif weapon.profile.continuous_fire:
		aim_tolerance = 14.0
	elif _is_twins_weapon():
		aim_tolerance = maxf(aim_tolerance, 12.5)
	elif _is_thunder_weapon():
		aim_tolerance = maxf(aim_tolerance, 11.5)
	var aligned := rad_to_deg(forward.angle_to(direction)) <= aim_tolerance
	var in_range := muzzle.global_position.distance_to(aim_point) <= weapon.profile.range_m * 0.96
	var ready_to_press := weapon.cooldown_remaining <= 0.0 and not weapon._charging
	var has_firing_solution := _target_visible or using_railgun_prediction
	weapon.set_external_trigger(
		_reaction_remaining <= 0.0
		and aligned
		and in_range
		and has_firing_solution
		and (ready_to_press or not weapon.profile.requires_charge)
	)


func _get_reaction_delay() -> float:
	if weapon == null or weapon.profile == null:
		return randf_range(0.24, 0.55)
	if weapon.profile.requires_charge:
		return randf_range(0.52, 0.92)
	if weapon.profile.splash_radius_m > 0.0:
		return randf_range(0.34, 0.68)
	if weapon.profile.continuous_fire:
		return randf_range(0.16, 0.38)
	if weapon.profile.shot_kind == WeaponProfile.ShotKind.PROJECTILE:
		return randf_range(0.20, 0.48)
	return randf_range(0.22, 0.52)


func _weapon_prefers_medium_range() -> bool:
	if weapon == null or weapon.profile == null:
		return false
	return (
		weapon.profile.shot_kind == WeaponProfile.ShotKind.HITSCAN
		and not weapon.profile.requires_charge
		and not weapon.profile.pierces_tanks
		and not weapon.profile.continuous_fire
		and weapon.profile.splash_radius_m <= 0.0
	)


func _on_weapon_fired(_recoil_impulse: float, _shot_direction: Vector3) -> void:
	if weapon == null or weapon.profile == null or weapon.profile.continuous_fire:
		return
	_reaction_remaining = maxf(_reaction_remaining, randf_range(0.08, 0.22))


func _find_cover_goal() -> bool:
	if tank == null or not is_instance_valid(_target):
		return false
	var space := tank.get_world_3d().direct_space_state
	var threat_point := _target.get_turret_aim_point()
	var best_score := INF
	var found := false
	for sample_index in 10:
		var angle := TAU * float(sample_index) / 10.0
		var radius := 10.0 + float(sample_index % 3) * 3.0
		var candidate := tank.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius
		var query := PhysicsRayQueryParameters3D.create(
			threat_point,
			candidate + Vector3.UP * 1.0,
			1
		)
		query.exclude = [_target.get_rid(), tank.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var score := tank.global_position.distance_squared_to(candidate)
		if score < best_score:
			best_score = score
			_cover_goal = candidate
			found = true
	return found


func _update_guard_scan() -> void:
	if turret == null or tank == null:
		return
	# Convoy crews remain visibly alert after a wave or mission: the turret scans
	# alternating lanes, but the weapon trigger is always released.
	var sweep_angle := sin(_guard_scan_phase) * deg_to_rad(56.0)
	var scan_direction := Basis(Vector3.UP, sweep_angle) * -tank.global_basis.z
	var scan_point := tank.global_position + scan_direction * 28.0 + Vector3.UP * 1.25
	turret.set_ai_aim(scan_point, true)
	if weapon != null:
		weapon.set_external_trigger(false)


func _on_tank_damaged(
	_victim: TankController,
	attacker: TankController,
	_amount: float
) -> void:
	if (
		attacker == null
		or attacker == tank
		or not attacker.is_alive
		or attacker.team_id == tank.team_id
	):
		return
	receive_alert(attacker)
	var dodge_chance := 0.86 if personality == "trickster" else (0.42 if personality == "patient" else 0.62)
	if randf() < dodge_chance:
		_evasion_remaining = randf_range(0.42, 0.78)
		_evasion_sign = -1.0 if randf() < 0.5 else 1.0
	# A hit alarms nearby teammates once. They still aim and navigate normally;
	# the alert only prevents the absurd AFK reaction while rounds land on them.
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var ally := node as TankController
		if (
			ally == null
			or ally == tank
			or not ally.is_alive
			or ally.team_id != tank.team_id
			or ally.global_position.distance_squared_to(tank.global_position) > 1225.0
		):
			continue
		var ally_ai := ally.get_node_or_null("CombatAI") as CombatBotController
		if ally_ai != null:
			ally_ai.receive_alert(attacker)


func receive_alert(attacker: TankController) -> void:
	if attacker == null or not attacker.is_alive or attacker.team_id == tank.team_id:
		return
	_alert_remaining = maxf(_alert_remaining, 7.0)
	guard_scan_enabled = false
	if not _alert_should_replace_target(attacker):
		# The shot is acknowledged, but a farther gunner cannot steal aggro from an
		# enemy already fighting this bot at close range.
		_target_lock_remaining = maxf(_target_lock_remaining, 4.0)
		return
	_target = attacker
	_target_lock_remaining = maxf(_target_lock_remaining, 8.5)
	_retarget_timer = 2.5
	_reaction_remaining = minf(_reaction_remaining if _reaction_remaining > 0.0 else 9.0, randf_range(0.12, 0.34))
	_cover_goal_valid = false


func _alert_should_replace_target(attacker: TankController) -> bool:
	if not is_instance_valid(_target) or not _target.is_alive or _target == attacker:
		return true
	var current_distance := tank.global_position.distance_to(_target.global_position)
	var attacker_distance := tank.global_position.distance_to(attacker.global_position)
	if attacker_distance > current_distance + 5.0:
		return false
	if current_distance <= 18.0 and attacker_distance > current_distance * 0.88:
		return false
	return (
		attacker_distance < current_distance * 0.78
		or (not _target_visible and _target_hidden_seconds > 2.2)
	)


func _stop_controls() -> void:
	if tank != null:
		tank.ai_throttle = 0.0
		tank.ai_steering = 0.0
	if weapon != null:
		weapon.set_external_trigger(false)
	if turret != null:
		turret.set_ai_aim(Vector3.ZERO, false)
