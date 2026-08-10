class_name GameModeManager
extends Node

const MODE_NAMES := ["PISTE DE TEST", "DEATHMATCH", "CONVOY AMBUSH 2.0 — REACTOR BREAKOUT"]
const TANK_SCENE := preload("res://scenes/tank/tank.tscn")
const ALLY_ORDERS := ["follow", "defend", "attack"]

@export var player_path: NodePath
@export var target_path: NodePath
@export var course_manager_path: NodePath
@export var hud_path: NodePath

var mode_index: int = 0
var player_score: int = 0
var enemy_score: int = 0
var mission_message: String = ""
var _mode_generation: int = 0
var _mission_finished: bool = false
var _player: TankController
var _target: TankController
var _courses: TestCourseManager
var _spawned_tanks: Array[TankController] = []
var _respawn_transforms: Dictionary = {}
var _convoy: TankController
var _ally: TankController
var _engineer: TankController
var _mode_label: Label
var _ally_order_label: Label
var _scoreboard_panel: PanelContainer
var _scoreboard_grid: GridContainer
var _scoreboard_refresh_remaining: float = 0.0
var _powerups: PowerupSpawner
var _deathmatch_scores: Dictionary = {}
var _convoy_phase: int = 0
var _generator_positions: Array[Vector3] = []
var _generator_progress: Array[float] = [0.0, 0.0]
var _generator_phase_elapsed: float = 0.0
var _generator_visuals: Array[Node3D] = []
var _route_choice: String = ""
var _survival_remaining: float = 0.0
var _reinforcement_timer: float = 0.0
var _reinforcement_wave: int = 0
var _juggernaut: TankController
var _ally_order_index: int = 0
var _mission_score: int = 0
var _convoy_enemy_respawns: int = 0
var _convoy_enemy_lives: Dictionary = {}
var _combat_stats: Dictionary = {}
var _route_choice_timer: float = 0.0
var _convoy_stuck_timer: float = 0.0
var _convoy_previous_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"game_mode_manager")
	_player = get_node_or_null(player_path) as TankController
	_target = get_node_or_null(target_path) as TankController
	_courses = get_node_or_null(course_manager_path) as TestCourseManager
	_create_mode_label()
	_create_ally_order_label()
	_create_scoreboard()
	_powerups = PowerupSpawner.new()
	_powerups.name = "PowerupDrops"
	get_parent().add_child.call_deferred(_powerups)
	call_deferred("select_mode", 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_game_mode"):
		select_mode((mode_index + 1) % MODE_NAMES.size())


func _process(delta: float) -> void:
	if Input.is_action_just_pressed(&"cycle_ally_order") and mode_index == 2:
		_cycle_ally_order()
	if mode_index == 2 and is_instance_valid(_convoy) and not _mission_finished:
		_process_convoy_breakout(delta)
	_update_scoreboard()
	_update_mode_label()
	_update_ally_order_label()


func select_mode(index: int) -> void:
	if _player == null or _target == null or _courses == null:
		return
	mode_index = posmod(index, MODE_NAMES.size())
	_mode_generation += 1
	_mission_finished = false
	mission_message = ""
	player_score = 0
	enemy_score = 0
	_deathmatch_scores.clear()
	_clear_battle()
	_combat_stats.clear()
	_convoy_phase = 0
	_generator_progress = [0.0, 0.0]
	_generator_phase_elapsed = 0.0
	_route_choice = ""
	_survival_remaining = 0.0
	_reinforcement_timer = 0.0
	_reinforcement_wave = 0
	_juggernaut = null
	_ally_order_index = 0
	_mission_score = 0
	_convoy_enemy_respawns = 0
	_convoy_enemy_lives.clear()
	_route_choice_timer = 0.0
	_convoy_stuck_timer = 0.0
	match mode_index:
		0:
			_setup_test_tracks()
		1:
			_setup_deathmatch()
		2:
			_setup_convoy_ambush()


func _setup_test_tracks() -> void:
	_courses.process_mode = Node.PROCESS_MODE_INHERIT
	_courses.select_course(0)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 110)))
	_register_combat_tank(_player, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 110)))
	_prepare_tank_loadout(_player, "viking", 0, "smoky", 0)
	_target.player_control = false
	_target.controller_enabled = false
	_target.team_id = 2
	_target.combat_name = "TEST TARGET"
	_target.reset_combat_state(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, 55)))
	_register_combat_tank(_target, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, 55)))
	_prepare_tank_loadout(_target, "viking", 0, "smoky", 0)
	_add_status_billboard(_target)
	mission_message = "M schimbă pista • G pornește Deathmatch"


func _setup_deathmatch() -> void:
	_courses.select_course(3)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 34)))
	_register_combat_tank(_player, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 34)))
	_deathmatch_scores[_player] = 0
	_configure_existing_bot(
		_target,
		"BOSULACHE MK II",
		2,
		Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, -34)),
		"viking",
		0,
		"smoky",
		0,
		"brawler",
		24.0
	)
	_target.team_id = 2
	_deathmatch_scores[_target] = 0
	var wasp := _spawn_bot("ȚÂNȚARU' TURBAT", 3, Vector3(-34, 0.15, 0), "wasp", 1, "firebird", 1, "flanker", 15.0, -1.0)
	var twins := _spawn_bot("GEMENII CU SCÂNTEI", 4, Vector3(34, 0.15, 0), "viking", 1, "twins", 1, "brawler", 22.0)
	var railgun := _spawn_bot("BUNICU' CU RAILGUN", 5, Vector3(0, 0.15, -48), "mammoth", 0, "railgun", 1, "sniper", 48.0)
	_deathmatch_scores[wasp] = 0
	_deathmatch_scores[twins] = 0
	_deathmatch_scores[railgun] = 0
	_powerups.set_spawn_points([
		Vector3(-43, 0, -43), Vector3(43, 0, -43),
		Vector3(-43, 0, 43), Vector3(43, 0, 43),
		Vector3(-23, 0, 0), Vector3(23, 0, 0),
	])
	_powerups.start(Vector3.ZERO, Vector2(42.0, 42.0))
	mission_message = "PRIMUL LA 8 ELIMINĂRI CÂȘTIGĂ"


func _setup_convoy_ambush() -> void:
	_courses.select_course(4)
	_courses.set_convoy_gate_open(false)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(-5, 0.15, 108)))
	_register_combat_tank(_player, Transform3D(Basis.IDENTITY, Vector3(-5, 0.15, 108)))
	_configure_existing_bot(
		_target,
		"BUTOIUL ATOMIC",
		1,
		Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 100)),
		"mammoth",
		1,
		"smoky",
		1,
		"convoy",
		20.0
	)
	_convoy = _target
	# The reactor still collides with the arena, but allied/enemy hulls can no
	# longer form an accidental roadblock around it.
	_convoy.collision_mask = 1
	var convoy_ai := _convoy.get_node("CombatAI") as CombatBotController
	convoy_ai.set_waypoints([Vector3(0, 0.15, 68), Vector3(0, 0.15, 42)])
	_add_reactor_beacon(_convoy)
	_ally = _spawn_bot("DORU MECANICU'", 1, Vector3(6, 0.15, 105), "viking", 1, "twins", 1, "escort", 25.0)
	var ally_ai := _ally.get_node("CombatAI") as CombatBotController
	ally_ai.follow_target = _player
	ally_ai.escort_slot_side = 1.0
	ally_ai.set_escort_order("follow")
	_engineer = _spawn_bot("GABI CU CHEIA", 1, Vector3(-10, 0.15, 104), "wasp", 1, "smoky", 1, "escort", 20.0)
	var engineer_ai := _engineer.get_node("CombatAI") as CombatBotController
	engineer_ai.follow_target = _player
	engineer_ai.escort_slot_side = -1.0
	engineer_ai.set_escort_order("follow")
	_spawn_bot("COSTEL PÂNDARU'", 2, Vector3(-20, 0.15, 78), "wasp", 1, "firebird", 1, "flanker", 14.0, -1.0)
	_spawn_bot("NĂȘICU' CU SMOKY", 2, Vector3(18, 0.15, 57), "viking", 1, "smoky", 1, "brawler", 23.0)
	_spawn_bot("FULGERICĂ", 2, Vector3(27, 0.15, 88), "wasp", 0, "twins", 0, "flanker", 18.0, 1.0)
	_powerups.set_spawn_points([
		Vector3(0, 0, 84), Vector3(-30, 0, 64), Vector3(30, 0, 51),
		Vector3(-29, 0, 16), Vector3(29, 0, 15), Vector3(-29, 0, -48),
		Vector3(29, 0, -62), Vector3(0, 0, -91),
	])
	_powerups.start(Vector3(0, 0, -18), Vector2(31.0, 102.0))
	_generator_positions = _courses.get_convoy_generator_positions()
	_create_generator_zones()
	_convoy_previous_position = _convoy.global_position
	mission_message = "FAZA 1/4 • ESCORTEAZĂ REACTORUL PÂNĂ LA POARTA GENERATOARELOR • J: FOLLOW"


func _add_reactor_beacon(convoy: TankController) -> void:
	var existing := convoy.get_node_or_null("ReactorBeacon")
	if existing != null:
		convoy.remove_child(existing)
		existing.queue_free()
	var beacon := Node3D.new()
	beacon.name = "ReactorBeacon"
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.10, 0.92, 1.0, 0.42)
	material.emission_enabled = true
	material.emission = Color(0.05, 0.72, 1.0)
	material.emission_energy_multiplier = 1.8
	var ring := CylinderMesh.new()
	ring.top_radius = 3.25
	ring.bottom_radius = 3.25
	ring.height = 0.055
	ring.radial_segments = 48
	ring.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = ring
	mesh.position.y = 0.08
	beacon.add_child(mesh)
	if not has_node("/root/GraphicsSettings") or get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank"):
		var light := OmniLight3D.new()
		light.position.y = 1.25
		light.light_color = Color(0.12, 0.80, 1.0)
		light.light_energy = 1.25
		light.omni_range = 7.0
		light.shadow_enabled = false
		beacon.add_child(light)
		light.add_to_group(&"dynamic_weapon_lights")
	convoy.add_child(beacon)


func _process_convoy_breakout(delta: float) -> void:
	if not _convoy.is_alive:
		_finish_mission(false, "CONVOIUL A FOST DISTRUS")
		return
	match _convoy_phase:
		0:
			_keep_convoy_moving(delta)
			if _convoy.global_position.z <= 46.0:
				_convoy_phase = 1
				_generator_phase_elapsed = 0.0
				_set_convoy_hold(true)
				_assign_allies_to_generators()
				_powerups.spawn_at("double_armor", Vector3(0, 9.5, 55))
				mission_message = "FAZA 2/4 • ȚINE CELE DOUĂ GENERATOARE 4 SECUNDE"
		1:
			_update_generator_capture(delta)
		2:
			_update_route_choice(delta)
		3:
			_keep_convoy_moving(delta)
			if _convoy.global_position.z <= -72.0:
				_begin_final_stand()
		4:
			_update_final_stand(delta)


func _update_generator_capture(delta: float) -> void:
	var previous_elapsed := _generator_phase_elapsed
	_generator_phase_elapsed += delta
	# Objective tanks receive a route-recovery pulse instead of sitting nose to
	# nose with cover or another hull for the rest of the match.
	if floori(previous_elapsed / 5.0) != floori(_generator_phase_elapsed / 5.0):
		for ally_tank: TankController in [_ally, _engineer]:
			if not is_instance_valid(ally_tank) or not ally_tank.is_alive:
				continue
			var objective_ai := ally_tank.get_node_or_null("CombatAI") as CombatBotController
			if objective_ai != null:
				objective_ai.force_route_recovery()
	var completed := 0
	for index in _generator_positions.size():
		var occupied := _tank_is_in_zone(_player, _generator_positions[index], 8.5)
		occupied = occupied or _tank_is_in_zone(_ally, _generator_positions[index], 8.5)
		occupied = occupied or _tank_is_in_zone(_engineer, _generator_positions[index], 8.5)
		# After twelve seconds, a surviving assigned engineer can finish the hack
		# remotely. This is a fail-safe, not the normal path, and prevents a deadlock.
		if _generator_phase_elapsed >= 12.0:
			var assigned_ally := _ally if index == 0 else _engineer
			occupied = occupied or (is_instance_valid(assigned_ally) and assigned_ally.is_alive)
		_generator_progress[index] = clampf(
			_generator_progress[index] + (delta if occupied else -delta * 0.28),
			0.0,
			4.0
		)
		_update_generator_visual(index)
		if _generator_progress[index] >= 4.0:
			completed += 1
	mission_message = "FAZA 2/4 • GENERATOARE  A %.1f/4s  •  B %.1f/4s" % [
		_generator_progress[0],
		_generator_progress[1],
	]
	if completed < 2:
		return
	_convoy_phase = 2
	_courses.set_convoy_gate_open(true)
	_restore_allies_to_escort()
	_convoy.current_health = minf(
		_convoy.current_health + _convoy.handling.maximum_health * 0.18,
		_convoy.handling.maximum_health
	)
	_convoy.health_changed.emit(_convoy.current_health, _convoy.handling.maximum_health)
	_route_choice_timer = 0.0
	mission_message = "ALEGE RUTA • STÂNGA: SCURTĂ/PERICULOASĂ • DREAPTA: LUNGĂ + REPAIR"


func _update_route_choice(delta: float) -> void:
	_route_choice_timer += delta
	if _player.is_alive and _player.global_position.z <= 30.0:
		if _player.global_position.x <= -8.0:
			_choose_route("short")
			return
		if _player.global_position.x >= 8.0:
			_choose_route("safe")
			return
	# The mission cannot remain frozen forever if the player is fighting near
	# the gate. After eight seconds the convoy takes the safer route itself.
	if _route_choice_timer >= 6.0:
		_choose_route("safe")


func _choose_route(route_name: String) -> void:
	if not _route_choice.is_empty():
		return
	_route_choice = route_name
	_convoy_phase = 3
	_convoy_stuck_timer = 0.0
	_convoy_previous_position = _convoy.global_position
	var convoy_ai := _convoy.get_node_or_null("CombatAI") as CombatBotController
	if route_name == "short":
		convoy_ai.set_waypoints([
			Vector3(-23, 0.15, 24), Vector3(-24, 0.15, -18),
			Vector3(-20, 0.15, -52), Vector3(0, 0.15, -76),
		])
		_spawn_bot("SHORT ROUTE WASP", 2, Vector3(-27, 0.15, 4), "wasp", 1, "firebird", 1, "flanker", 13.0, 1.0)
		_spawn_bot("SHORT ROUTE VIKING", 2, Vector3(-23, 0.15, -30), "viking", 1, "smoky", 1, "brawler", 20.0)
		_spawn_bot("SHORT ROUTE RAILGUN", 2, Vector3(-12, 0.15, -62), "mammoth", 0, "railgun", 1, "sniper", 48.0)
		mission_message = "FAZA 3/4 • RUTA SCURTĂ — AMBUSCADĂ GREA"
	else:
		convoy_ai.set_waypoints([
			Vector3(22, 0.15, 25), Vector3(27, 0.15, 1),
			Vector3(27, 0.15, -47), Vector3(18, 0.15, -62),
			Vector3(0, 0.15, -76),
		])
		_spawn_bot("SAFE ROUTE TWINS", 2, Vector3(27, 0.15, -12), "viking", 0, "twins", 1, "brawler", 22.0)
		_spawn_bot("SAFE ROUTE SNIPER", 2, Vector3(12, 0.15, -66), "mammoth", 0, "railgun", 0, "sniper", 50.0)
		_powerups.spawn_at("repair_kit", Vector3(26, 9.5, -35))
		mission_message = "FAZA 3/4 • RUTA LUNGĂ — REPAIR KIT LA DREAPTA"


func _begin_final_stand() -> void:
	_convoy_phase = 4
	_set_convoy_hold(true)
	_survival_remaining = 75.0
	_reinforcement_timer = 14.0
	_reinforcement_wave = 0
	_juggernaut = _spawn_bot(
		"MAMMOTH JUGGERNAUT", 2, Vector3(0, 0.15, -106),
		"mammoth", 1, "railgun", 1, "brawler", 28.0
	)
	_spawn_bot("FINAL WASP A", 2, Vector3(-26, 0.15, -89), "wasp", 1, "firebird", 1, "flanker", 14.0, -1.0)
	_spawn_bot("FINAL WASP B", 2, Vector3(26, 0.15, -89), "wasp", 0, "twins", 1, "flanker", 17.0, 1.0)
	mission_message = "FAZA 4/4 • APĂRĂ REACTORUL 75s ȘI DISTRUGE JUGGERNAUT-UL"


func _update_final_stand(delta: float) -> void:
	_survival_remaining = maxf(_survival_remaining - delta, 0.0)
	_reinforcement_timer -= delta
	if _reinforcement_timer <= 0.0 and _survival_remaining > 0.0:
		_reinforcement_timer = 18.0
		_reinforcement_wave += 1
		var side := -1.0 if _reinforcement_wave % 2 == 0 else 1.0
		_spawn_bot(
			"REINFORCEMENT %d" % _reinforcement_wave,
			2,
			Vector3(side * 29.0, 0.15, -98),
			"wasp" if _reinforcement_wave % 2 == 0 else "viking",
			1,
			"twins" if _reinforcement_wave % 2 == 0 else "smoky",
			1,
			"flanker" if _reinforcement_wave % 2 == 0 else "brawler",
			18.0,
			side
		)
	var boss_alive := is_instance_valid(_juggernaut) and _juggernaut.is_alive
	mission_message = "FAZA 4/4 • EXTRACȚIE %.0fs • JUGGERNAUT %s • J: %s" % [
		_survival_remaining,
		"ACTIV" if boss_alive else "DISTRUS",
		ALLY_ORDERS[_ally_order_index].to_upper(),
	]
	if _survival_remaining <= 0.0 and not boss_alive:
		var health_ratio := _convoy.current_health / maxf(_convoy.handling.maximum_health, 1.0)
		_mission_score = roundi(2500.0 + health_ratio * 2500.0 + (600.0 if _route_choice == "short" else 300.0))
		_finish_mission(true, "REACTOR EXTRAS • SCOR %d" % _mission_score)


func _tank_is_in_zone(tank: TankController, position_value: Vector3, radius: float) -> bool:
	if not is_instance_valid(tank) or not tank.is_alive:
		return false
	var offset := tank.global_position - position_value
	offset.y = 0.0
	return offset.length() <= radius


func _set_convoy_hold(locked: bool) -> void:
	var convoy_ai := _convoy.get_node_or_null("CombatAI") as CombatBotController
	if convoy_ai != null:
		convoy_ai.set_movement_locked(locked)


func _cycle_ally_order() -> void:
	if not is_instance_valid(_ally):
		return
	_ally_order_index = (_ally_order_index + 1) % ALLY_ORDERS.size()
	_apply_current_ally_order()
	mission_message = "ALLY ORDER: %s" % ALLY_ORDERS[_ally_order_index].to_upper()


func _apply_current_ally_order() -> void:
	var order_name: String = ALLY_ORDERS[_ally_order_index]
	for ally_tank: TankController in [_ally, _engineer]:
		if not is_instance_valid(ally_tank):
			continue
		var ally_ai := ally_tank.get_node_or_null("CombatAI") as CombatBotController
		if ally_ai == null:
			continue
		ally_ai.role = "escort"
		ally_ai.follow_target = _convoy if order_name == "defend" else _player
		ally_ai.set_escort_order(order_name)


func _assign_allies_to_generators() -> void:
	if _generator_positions.size() < 2:
		return
	var objective_allies: Array[TankController] = [_ally, _engineer]
	for index in objective_allies.size():
		var ally_tank := objective_allies[index]
		if not is_instance_valid(ally_tank):
			continue
		var ai := ally_tank.get_node_or_null("CombatAI") as CombatBotController
		if ai != null:
			ai.role = "convoy"
			ai.set_waypoints([_generator_positions[index]])
			ally_tank.armor_multiplier = 0.62


func _restore_allies_to_escort() -> void:
	for ally_tank: TankController in [_ally, _engineer]:
		if not is_instance_valid(ally_tank):
			continue
		var ai := ally_tank.get_node_or_null("CombatAI") as CombatBotController
		ally_tank.armor_multiplier = 1.0
	_apply_current_ally_order()


func _keep_convoy_moving(delta: float) -> void:
	if not is_instance_valid(_convoy):
		return
	var moved := _convoy.global_position.distance_to(_convoy_previous_position)
	_convoy_previous_position = _convoy.global_position
	if moved < 0.012:
		_convoy_stuck_timer += delta
	else:
		_convoy_stuck_timer = maxf(_convoy_stuck_timer - delta * 2.0, 0.0)
	if _convoy_stuck_timer < 3.2:
		return
	var convoy_ai := _convoy.get_node_or_null("CombatAI") as CombatBotController
	if convoy_ai != null:
		convoy_ai.force_route_recovery()
	_convoy_stuck_timer = 0.0


func _create_generator_zones() -> void:
	for index in _generator_positions.size():
		var root := Node3D.new()
		root.name = "GeneratorZone%d" % (index + 1)
		root.position = _generator_positions[index]
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(1.0, 0.38, 0.08, 0.68)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.24, 0.04)
		material.emission_energy_multiplier = 1.4
		var mesh := CylinderMesh.new()
		mesh.top_radius = 6.0
		mesh.bottom_radius = 6.0
		mesh.height = 0.08
		mesh.radial_segments = 40
		mesh.material = material
		root.set_meta("capture_material", material)
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "CaptureDisc"
		mesh_instance.mesh = mesh
		root.add_child(mesh_instance)
		var label := Label3D.new()
		label.name = "CaptureLabel"
		label.text = "GENERATOR %s" % ("A" if index == 0 else "B")
		label.position.y = 1.0
		label.font_size = 48
		label.outline_size = 10
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(label)
		get_parent().add_child(root)
		_generator_visuals.append(root)


func _update_generator_visual(index: int) -> void:
	if index >= _generator_visuals.size() or not is_instance_valid(_generator_visuals[index]):
		return
	var root := _generator_visuals[index]
	var material := root.get_meta("capture_material", null) as StandardMaterial3D
	if material == null:
		return
	var ratio := clampf(_generator_progress[index] / 4.0, 0.0, 1.0)
	material.albedo_color = Color(lerpf(1.0, 0.18, ratio), lerpf(0.38, 1.0, ratio), 0.12, 0.68)
	material.emission = Color(lerpf(1.0, 0.12, ratio), lerpf(0.24, 1.0, ratio), 0.08)
	var label := root.get_node("CaptureLabel") as Label3D
	label.text = "GENERATOR %s  %.0f%%" % ["A" if index == 0 else "B", ratio * 100.0]


func _configure_existing_bot(
	tank: TankController,
	label: String,
	team: int,
	spawn_transform: Transform3D,
	hull: String,
	hull_mod: int,
	weapon_name: String,
	weapon_mod: int,
	role: String,
	preferred_range: float
) -> void:
	tank.player_control = false
	tank.controller_enabled = true
	tank.team_id = team
	tank.combat_name = label
	_prepare_tank_loadout(tank, hull, hull_mod, weapon_name, weapon_mod)
	tank.reset_combat_state(spawn_transform)
	_attach_bot_ai(tank, role, preferred_range)
	_register_combat_tank(tank, spawn_transform)
	_add_status_billboard(tank)


func _spawn_bot(
	label: String,
	team: int,
	position: Vector3,
	hull: String,
	hull_mod: int,
	weapon_name: String,
	weapon_mod: int,
	role: String,
	preferred_range: float,
	flank_sign: float = 1.0
) -> TankController:
	var tank := TANK_SCENE.instantiate() as TankController
	tank.name = label.replace(" ", "")
	tank.player_control = false
	tank.controller_enabled = true
	tank.team_id = team
	tank.combat_name = label
	get_parent().add_child(tank)
	var spawn_basis := Basis(Vector3.UP, PI if team == 2 else 0.0)
	var spawn_transform := Transform3D(spawn_basis, position)
	_prepare_tank_loadout(tank, hull, hull_mod, weapon_name, weapon_mod)
	tank.reset_combat_state(spawn_transform)
	var ai := _attach_bot_ai(tank, role, preferred_range)
	ai.flank_sign = flank_sign
	_spawned_tanks.append(tank)
	_register_combat_tank(tank, spawn_transform)
	_add_status_billboard(tank)
	return tank


func _prepare_tank_loadout(
	tank: TankController,
	hull: String,
	hull_mod: int,
	weapon_name: String,
	weapon_mod: int
) -> void:
	var hulls := tank.get_node_or_null("HullLoadout") as HullLoadoutController
	if hulls != null:
		hulls.modification = hull_mod
		hulls.select_hull(hull)
	var weapons := tank.get_node_or_null("Loadout") as TankLoadoutController
	if weapons != null:
		weapons.modification = weapon_mod
		weapons.select_weapon(weapon_name)


func _attach_bot_ai(tank: TankController, role: String, preferred_range: float) -> CombatBotController:
	var existing := tank.get_node_or_null("CombatAI")
	if existing != null:
		existing.queue_free()
	var ai := CombatBotController.new()
	ai.name = "CombatAI"
	ai.role = role
	ai.preferred_range = preferred_range
	tank.add_child(ai)
	return ai


func _register_combat_tank(tank: TankController, spawn_transform: Transform3D) -> void:
	_respawn_transforms[tank] = spawn_transform
	_combat_stats[tank] = {"kills": 0, "deaths": 0}
	if mode_index == 2 and tank.team_id == 2:
		_convoy_enemy_lives[tank] = 1
	if not tank.died.is_connected(_on_tank_died):
		tank.died.connect(_on_tank_died)


func _on_tank_died(victim: TankController, attacker: TankController) -> void:
	_spawn_death_explosion(victim)
	if _mission_finished:
		return
	var victim_stats: Dictionary = _combat_stats.get(victim, {"kills": 0, "deaths": 0})
	victim_stats["deaths"] = int(victim_stats.get("deaths", 0)) + 1
	_combat_stats[victim] = victim_stats
	if attacker != null and attacker != victim:
		var attacker_stats: Dictionary = _combat_stats.get(attacker, {"kills": 0, "deaths": 0})
		attacker_stats["kills"] = int(attacker_stats.get("kills", 0)) + 1
		_combat_stats[attacker] = attacker_stats
	if mode_index == 0:
		_deactivate_after_explosion(victim, 3.15)
		_schedule_respawn(victim, 4.0)
		return
	if mode_index == 1:
		if attacker != null and attacker != victim:
			var attacker_score := int(_deathmatch_scores.get(attacker, 0)) + 1
			_deathmatch_scores[attacker] = attacker_score
			player_score = int(_deathmatch_scores.get(_player, 0))
			enemy_score = _get_best_bot_score()
			if attacker_score >= 8:
				_finish_mission(
					attacker == _player,
					"DEATHMATCH CÂȘTIGAT — 8 ELIMINĂRI"
					if attacker == _player
					else "%s A CÂȘTIGAT DEATHMATCH" % attacker.combat_name
				)
	elif mode_index == 2:
		if victim == _convoy:
			_deactivate_after_explosion(victim, 3.15)
			_finish_mission(false, "CONVOIUL A FOST DISTRUS")
			return
	_deactivate_after_explosion(victim, 3.15)
	if mode_index == 1:
		_schedule_respawn(victim, 4.0 if victim == _player else 5.0)
	elif victim == _player or victim == _ally or victim == _engineer:
		_schedule_respawn(victim, 4.0 if victim == _player else 5.0)
	elif victim.team_id == 2 and victim != _juggernaut:
		var lives_remaining := int(_convoy_enemy_lives.get(victim, 0))
		if lives_remaining > 0:
			_convoy_enemy_lives[victim] = lives_remaining - 1
			_schedule_respawn(victim, 6.0)
			_convoy_enemy_respawns += 1


func _spawn_death_explosion(victim: TankController) -> void:
	if victim == null:
		return
	var effect := TankDeathExplosion.new()
	get_parent().add_child(effect)
	effect.global_position = victim.global_position


func _deactivate_after_explosion(tank: TankController, delay: float) -> void:
	var generation := _mode_generation
	get_tree().create_timer(1.55).timeout.connect(func() -> void:
		if generation != _mode_generation or not is_instance_valid(tank) or tank.is_alive:
			return
		var visuals := tank.get_node_or_null("SuspensionRig/TankVisuals") as TankVisualAssembler
		if visuals == null:
			return
		var fade_tween := create_tween()
		fade_tween.tween_method(visuals.set_death_fade, 0.0, 1.0, 1.45)
	)
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if (
			generation != _mode_generation
			or not is_instance_valid(tank)
			or tank.is_alive
		):
			return
		tank.deactivate_for_respawn()
	)


func _schedule_respawn(tank: TankController, delay: float) -> void:
	var generation := _mode_generation
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if generation != _mode_generation or not is_instance_valid(tank) or _mission_finished:
			return
		var spawn_transform: Transform3D = _respawn_transforms.get(tank, tank.global_transform)
		if mode_index == 2 and is_instance_valid(_convoy):
			spawn_transform = _get_convoy_respawn_transform(tank)
		tank.reset_combat_state(spawn_transform)
		if mode_index == 2 and _convoy_phase == 1 and (tank == _ally or tank == _engineer):
			_assign_allies_to_generators()
			return
		if tank == _ally:
			var ally_ai := tank.get_node_or_null("CombatAI") as CombatBotController
			if ally_ai != null:
				_apply_current_ally_order()
		elif tank == _engineer:
			var engineer_ai := tank.get_node_or_null("CombatAI") as CombatBotController
			if engineer_ai != null:
				_apply_current_ally_order()
	)


func _get_convoy_respawn_transform(tank: TankController) -> Transform3D:
	if not is_instance_valid(_convoy):
		return _respawn_transforms.get(tank, tank.global_transform)
	var basis := Basis(Vector3.UP, PI if tank.team_id == 2 else 0.0)
	if tank.team_id == 1:
		var side := -1.0 if tank == _player else 1.0
		var origin := (
			_convoy.global_position
			+ _convoy.global_basis.z.normalized() * 10.0
			+ _convoy.global_basis.x.normalized() * side * 6.5
		)
		origin.y = 0.15
		return Transform3D(basis, origin)
	var enemy_side := -1.0 if tank.get_instance_id() % 2 == 0 else 1.0
	var enemy_origin := Vector3(
		enemy_side * 29.0,
		0.15,
		clampf(_convoy.global_position.z - 28.0, -107.0, 84.0)
	)
	return Transform3D(basis, enemy_origin)


func _finish_mission(success: bool, message: String) -> void:
	if _mission_finished:
		return
	_mission_finished = true
	mission_message = ("✓ " if success else "✕ ") + message + "  •  G pentru alt mod"
	if _powerups != null:
		_powerups.enabled = false


func _get_best_bot_score() -> int:
	var best := 0
	for combatant: Variant in _deathmatch_scores.keys():
		if combatant == _player:
			continue
		best = maxi(best, int(_deathmatch_scores[combatant]))
	return best


func _clear_battle() -> void:
	if _powerups != null:
		_powerups.stop()
	for tank: TankController in _spawned_tanks:
		if is_instance_valid(tank):
			tank.queue_free()
	_spawned_tanks.clear()
	for generator: Node3D in _generator_visuals:
		if is_instance_valid(generator):
			generator.queue_free()
	_generator_visuals.clear()
	for projectile: Node in get_parent().find_children("*", "PlasmaProjectile", true, false):
		projectile.queue_free()
	_respawn_transforms.clear()
	_convoy = null
	_ally = null
	_engineer = null
	_remove_ai(_target)
	_target.visible = true
	_target.freeze = false
	_target.collision_layer = 2
	_target.collision_mask = 3


func _remove_ai(tank: TankController) -> void:
	if tank == null:
		return
	var ai := tank.get_node_or_null("CombatAI")
	if ai != null:
		tank.remove_child(ai)
		ai.queue_free()
	var weapon := tank.get_node_or_null("SuspensionRig/TurretPivot/Weapon") as HitscanWeapon
	if weapon != null:
		weapon.set_external_trigger(false)


func _add_status_billboard(tank: TankController) -> void:
	var old := tank.get_node_or_null("StatusBillboard")
	if old != null:
		old.queue_free()
	var billboard := TankStatusBillboard.new()
	billboard.name = "StatusBillboard"
	tank.add_child(billboard)
	billboard.configure(tank)


func _create_mode_label() -> void:
	var hud := get_node_or_null(hud_path) as CanvasLayer
	if hud == null:
		return
	_mode_label = Label.new()
	_mode_label.name = "GameModeStatus"
	_mode_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mode_label.position = Vector2(-630, 16)
	_mode_label.size = Vector2(610, 82)
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mode_label.add_theme_font_size_override("font_size", 18)
	_mode_label.add_theme_color_override("font_color", Color(0.92, 1.0, 0.96))
	_mode_label.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.04, 0.92))
	_mode_label.add_theme_constant_override("outline_size", 8)
	hud.add_child(_mode_label)


func _create_ally_order_label() -> void:
	var hud := get_node_or_null(hud_path) as CanvasLayer
	if hud == null:
		return
	_ally_order_label = Label.new()
	_ally_order_label.name = "AllyOrderStatus"
	_ally_order_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ally_order_label.position = Vector2(-365, -84)
	_ally_order_label.size = Vector2(345, 44)
	_ally_order_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ally_order_label.add_theme_font_size_override("font_size", 18)
	_ally_order_label.add_theme_color_override("font_color", Color(0.38, 0.92, 1.0))
	_ally_order_label.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.04, 0.95))
	_ally_order_label.add_theme_constant_override("outline_size", 7)
	hud.add_child(_ally_order_label)


func _update_ally_order_label() -> void:
	if _ally_order_label == null:
		return
	_ally_order_label.visible = mode_index == 2
	if not _ally_order_label.visible:
		return
	var objective_note := " • OBJECTIVE OVERRIDE" if _convoy_phase == 1 else ""
	_ally_order_label.text = "J: ALLY ORDER  %s%s" % [
		ALLY_ORDERS[_ally_order_index].to_upper(), objective_note
	]


func _create_scoreboard() -> void:
	var hud := get_node_or_null(hud_path) as CanvasLayer
	if hud == null:
		return
	_scoreboard_panel = PanelContainer.new()
	_scoreboard_panel.name = "Scoreboard"
	_scoreboard_panel.set_anchors_preset(Control.PRESET_CENTER)
	_scoreboard_panel.position = Vector2(-520, -280)
	_scoreboard_panel.size = Vector2(1040, 560)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.04, 0.055, 0.96)
	style.border_color = Color(0.18, 0.82, 0.72, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	_scoreboard_panel.add_theme_stylebox_override("panel", style)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	_scoreboard_panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	var title := Label.new()
	title.text = "RECOIL ARENA — SCOREBOARD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.36, 1.0, 0.78))
	content.add_child(title)
	var separator := HSeparator.new()
	separator.modulate = Color(0.25, 0.85, 0.74, 0.65)
	content.add_child(separator)
	_scoreboard_grid = GridContainer.new()
	_scoreboard_grid.name = "ScoreboardGrid"
	_scoreboard_grid.columns = 7
	_scoreboard_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scoreboard_grid.add_theme_constant_override("h_separation", 26)
	_scoreboard_grid.add_theme_constant_override("v_separation", 9)
	content.add_child(_scoreboard_grid)
	var footer := Label.new()
	footer.text = "Ține TAB apăsat pentru statistici"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 15)
	footer.add_theme_color_override("font_color", Color(0.58, 0.70, 0.76))
	content.add_child(footer)
	hud.add_child(_scoreboard_panel)
	_scoreboard_panel.visible = false


func _update_scoreboard() -> void:
	if _scoreboard_panel == null or _scoreboard_grid == null:
		return
	_scoreboard_panel.visible = Input.is_action_pressed(&"show_scoreboard")
	if not _scoreboard_panel.visible:
		_scoreboard_refresh_remaining = 0.0
		return
	_scoreboard_refresh_remaining -= get_process_delta_time()
	if _scoreboard_refresh_remaining > 0.0:
		return
	_scoreboard_refresh_remaining = 0.12
	for child: Node in _scoreboard_grid.get_children():
		_scoreboard_grid.remove_child(child)
		child.queue_free()
	for heading in ["NUME", "ECHIPĂ", "HULL", "TURETĂ", "K", "D", "HP"]:
		_add_scoreboard_cell(heading, true, Color(0.42, 1.0, 0.80))
	var combatants: Array[TankController] = []
	for tank_value: Variant in _combat_stats.keys():
		var tank := tank_value as TankController
		if is_instance_valid(tank):
			combatants.append(tank)
	combatants.sort_custom(func(a: TankController, b: TankController) -> bool:
		if a.team_id != b.team_id:
			return a.team_id < b.team_id
		var a_stats: Dictionary = _combat_stats.get(a, {})
		var b_stats: Dictionary = _combat_stats.get(b, {})
		return int(a_stats.get("kills", 0)) > int(b_stats.get("kills", 0))
	)
	for tank: TankController in combatants:
		var hulls := tank.get_node_or_null("HullLoadout") as HullLoadoutController
		var weapons := tank.get_node_or_null("Loadout") as TankLoadoutController
		var stats: Dictionary = _combat_stats.get(tank, {})
		var hull_label := hulls.hull_name.to_upper() if hulls != null else "?"
		var weapon_label := weapons.weapon_name.to_upper() if weapons != null else "?"
		var row_color := Color(0.50, 0.90, 1.0) if tank.team_id == 1 else Color(1.0, 0.58, 0.48)
		var team_label := "TU" if tank == _player else ("ALIAȚI" if tank.team_id == 1 else "INAMICI")
		_add_scoreboard_cell(tank.combat_name.left(24), false, row_color)
		_add_scoreboard_cell(team_label, false, row_color)
		_add_scoreboard_cell(hull_label)
		_add_scoreboard_cell(weapon_label)
		_add_scoreboard_cell(str(int(stats.get("kills", 0))))
		_add_scoreboard_cell(str(int(stats.get("deaths", 0))))
		_add_scoreboard_cell("%d / %d" % [roundi(tank.current_health), roundi(tank.handling.maximum_health)])


func _add_scoreboard_cell(
	text_value: String,
	header: bool = false,
	color: Color = Color(0.90, 0.96, 0.98)
) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 17 if header else 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _scoreboard_grid.get_child_count() % 7 == 0:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.y = 28.0
	_scoreboard_grid.add_child(label)


func _update_mode_label() -> void:
	if _mode_label == null:
		return
	var score_line := ""
	if mode_index == 1:
		score_line = "  •  PLAYER %d — %d BOT LEADER" % [player_score, enemy_score]
	elif mode_index == 2 and is_instance_valid(_convoy):
		var progress := clampf(inverse_lerp(100.0, -112.0, _convoy.global_position.z), 0.0, 1.0)
		var route_label := "NEALEASĂ" if _route_choice.is_empty() else _route_choice.to_upper()
		score_line = "  •  CONVOY %d%%  •  FAZA %d/4  •  RUTA %s" % [
			roundi(progress * 100.0),
			mini(_convoy_phase + 1, 4),
			route_label,
		]
	_mode_label.text = "G: MOD  •  %s%s\n%s" % [MODE_NAMES[mode_index], score_line, mission_message]
