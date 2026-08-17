class_name GameModeManager
extends Node

const RuntimeAssets = preload("res://scripts/assets/runtime_asset_loader.gd")

const MODE_NAMES := [
	"TEST TRACKS",
	"DEATHMATCH",
	"CONVOY AMBUSH 2.0 — REACTOR BREAKOUT",
	"OFFLINE MISSION — GREEN SECTOR: LOST SIGNAL",
	"CAPTURE THE FLAG — TWIN BRIDGES",
	"CONTROL POINTS — TRIAD FOUNDRY",
]
const TANK_SCENE := preload("res://scenes/tank/tank.tscn")
const ENEMY_ROSTER := [
	{"name": "CAPTAIN RICOCHET", "hull": "viking", "hull_mod": 0, "weapon": "smoky", "weapon_mod": 1, "role": "brawler", "range": 25.0, "personality": "aggressive"},
	{"name": "PURPLE TAXI", "hull": "wasp", "hull_mod": 1, "weapon": "twins", "weapon_mod": 2, "role": "flanker", "range": 20.0, "personality": "trickster"},
	{"name": "QUIET THUNDER", "hull": "mammoth", "hull_mod": 0, "weapon": "thunder", "weapon_mod": 1, "role": "brawler", "range": 30.0, "personality": "patient"},
	{"name": "LAST WARNING", "hull": "viking", "hull_mod": 1, "weapon": "railgun", "weapon_mod": 0, "role": "sniper", "range": 52.0, "personality": "cautious"},
	{"name": "HOT WHEELS", "hull": "wasp", "hull_mod": 0, "weapon": "firebird", "weapon_mod": 1, "role": "flanker", "range": 15.0, "personality": "aggressive"},
	{"name": "TWO BARRELS TONY", "hull": "viking", "hull_mod": 2, "weapon": "twins", "weapon_mod": 1, "role": "brawler", "range": 22.0, "personality": "adaptive"},
	{"name": "MAMMOTH ON BREAK", "hull": "mammoth", "hull_mod": 1, "weapon": "smoky", "weapon_mod": 2, "role": "brawler", "range": 27.0, "personality": "patient"},
	{"name": "PEEK INSURANCE", "hull": "wasp", "hull_mod": 2, "weapon": "railgun", "weapon_mod": 1, "role": "sniper", "range": 48.0, "personality": "trickster"},
	{"name": "SPLASH ACCOUNTANT", "hull": "viking", "hull_mod": 0, "weapon": "thunder", "weapon_mod": 2, "role": "brawler", "range": 28.0, "personality": "cautious"},
	{"name": "SMOKE DETECTOR", "hull": "wasp", "hull_mod": 1, "weapon": "smoky", "weapon_mod": 0, "role": "flanker", "range": 23.0, "personality": "adaptive"},
	{"name": "FOREST BARBECUE", "hull": "viking", "hull_mod": 1, "weapon": "firebird", "weapon_mod": 0, "role": "brawler", "range": 14.0, "personality": "trickster"},
	{"name": "RAILWAY INSPECTOR", "hull": "mammoth", "hull_mod": 2, "weapon": "railgun", "weapon_mod": 2, "role": "sniper", "range": 58.0, "personality": "patient"},
	{"name": "YELLOW PROBLEM", "hull": "wasp", "hull_mod": 2, "weapon": "twins", "weapon_mod": 2, "role": "flanker", "range": 19.0, "personality": "aggressive"},
	{"name": "CLOSE RANGE LAWYER", "hull": "mammoth", "hull_mod": 0, "weapon": "thunder", "weapon_mod": 0, "role": "brawler", "range": 26.0, "personality": "aggressive"},
	{"name": "COVER CAMPER", "hull": "viking", "hull_mod": 2, "weapon": "railgun", "weapon_mod": 0, "role": "sniper", "range": 55.0, "personality": "cautious"},
	{"name": "PLASMA COURIER", "hull": "viking", "hull_mod": 0, "weapon": "twins", "weapon_mod": 0, "role": "flanker", "range": 21.0, "personality": "trickster"},
	{"name": "HEAVY RECEIPT", "hull": "mammoth", "hull_mod": 1, "weapon": "firebird", "weapon_mod": 2, "role": "brawler", "range": 16.0, "personality": "patient"},
	{"name": "NO REFUNDS", "hull": "wasp", "hull_mod": 0, "weapon": "thunder", "weapon_mod": 1, "role": "flanker", "range": 27.0, "personality": "adaptive"},
	{"name": "SIDE QUEST", "hull": "viking", "hull_mod": 1, "weapon": "smoky", "weapon_mod": 1, "role": "flanker", "range": 24.0, "personality": "trickster"},
	{"name": "SLOW BUT ANGRY", "hull": "mammoth", "hull_mod": 2, "weapon": "smoky", "weapon_mod": 0, "role": "brawler", "range": 25.0, "personality": "aggressive"},
	{"name": "MISSED ME", "hull": "wasp", "hull_mod": 2, "weapon": "railgun", "weapon_mod": 2, "role": "sniper", "range": 50.0, "personality": "aggressive"},
	{"name": "BRIDGE TROLL", "hull": "viking", "hull_mod": 0, "weapon": "thunder", "weapon_mod": 0, "role": "brawler", "range": 27.0, "personality": "patient"},
	{"name": "TWIN TROUBLE", "hull": "mammoth", "hull_mod": 0, "weapon": "twins", "weapon_mod": 1, "role": "brawler", "range": 23.0, "personality": "cautious"},
	{"name": "SPICY MOSQUITO", "hull": "wasp", "hull_mod": 1, "weapon": "firebird", "weapon_mod": 1, "role": "flanker", "range": 15.0, "personality": "trickster"},
]
const ALLY_ORDERS := ["follow", "defend", "attack"]
const CONVOY_PHASE_DURATIONS := [95.0, 90.0, 120.0, 110.0]
const OFFLINE_FRAGMENT_KILL_THRESHOLDS := [2, 5, 8]
const OFFLINE_SCAN_DURATION := 4.5
const CASTLE_SWITCH_DURATION := 1.35
const SCOREBOARD_MAX_ROWS := 24
const SCOREBOARD_HEADINGS := ["NICKNAME", "LOADOUT", "DESTROYED", "LOST", "D/L", "HP"]
const SCOREBOARD_WIDTHS := [236.0, 252.0, 88.0, 64.0, 64.0, 112.0]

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
var _scoreboard_grid: VBoxContainer
var _scoreboard_title: Label
var _scoreboard_summary: Label
var _scoreboard_rows: Array[Dictionary] = []
var _scoreboard_was_visible: bool = false
var _scoreboard_refresh_remaining: float = 0.0
var _powerups: PowerupSpawner
var _deathmatch_scores: Dictionary = {}
var _convoy_phase: int = 0
var _generator_phase_elapsed: float = 0.0
var _reinforcement_timer: float = 0.0
var _reinforcement_wave: int = 0
var _juggernaut: TankController
var _ally_order_index: int = 0
var _mission_score: int = 0
var _convoy_enemy_respawns: int = 0
var _convoy_enemy_lives: Dictionary = {}
var _combat_stats: Dictionary = {}
var _convoy_stuck_timer: float = 0.0
var _convoy_previous_position: Vector3 = Vector3.ZERO
var _convoy_last_alive_enemies: int = 0
var _convoy_repair_cooldown: float = 0.0
var _offline_fragment_positions: Array[Vector3] = []
var _offline_fragment_visuals: Array[Node3D] = []
var _offline_fragments_collected: int = 0
var _offline_kills: int = 0
var _offline_required_kills: int = 5
var _offline_stage: int = 0
var _offline_scan_progress: Array[float] = [0.0, 0.0, 0.0]
var _offline_scan_complete: Array[bool] = [false, false, false]
var _offline_extraction: Node3D
var _offline_companion: TankController
var _offline_support_ally: TankController
var _offline_castle_switch_visuals: Array[Node3D] = []
var _offline_castle_switch_progress: Array[float] = [0.0, 0.0, 0.0]
var _offline_castle_switch_complete: Array[bool] = [false, false, false]
var _offline_disco_root: Node3D
var _radio_label: Label
var _radio_player: AudioStreamPlayer
var _radio_remaining: float = 0.0
var _ui_refresh_remaining: float = 0.0
var _battle_menu: BattleMenu
var _objective_mode: TeamObjectiveController
var _match_target: int = 12
var _selected_map: String = "steelworks"
var _gold_alert_label: Label
var _gold_alert_remaining: float = 0.0
var _gold_alert_audio: AudioStreamPlayer
var _active_mode_id: String = "test_tracks"
var _enemy_roster_indices: Array[int] = []
var _enemy_roster_cursor: int = 0
var _recent_enemy_names: Array[String] = []
var _current_enemy_names: Array[String] = []


func _ready() -> void:
	add_to_group(&"game_mode_manager")
	_player = get_node_or_null(player_path) as TankController
	_target = get_node_or_null(target_path) as TankController
	_courses = get_node_or_null(course_manager_path) as TestCourseManager
	_create_mode_label()
	_create_ally_order_label()
	_create_scoreboard()
	_create_radio_hud()
	_create_battle_menu()
	_powerups = PowerupSpawner.new()
	_powerups.name = "PowerupDrops"
	get_parent().add_child.call_deferred(_powerups)
	_powerups.gold_box_alert.connect(_on_gold_box_alert)
	call_deferred("select_mode", 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_game_mode"):
		if _battle_menu != null:
			_battle_menu.toggle_menu()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed(&"cycle_ally_order") and mode_index == 2:
		_cycle_ally_order()
	if mode_index == 2 and is_instance_valid(_convoy) and not _mission_finished:
		_process_convoy_breakout(delta)
	elif mode_index == 3 and not _mission_finished:
		_process_offline_mission(delta)
	_update_radio(delta)
	_update_gold_alert(delta)
	_update_scoreboard()
	_ui_refresh_remaining -= delta
	if _ui_refresh_remaining <= 0.0:
		_ui_refresh_remaining = 0.10
		_update_mode_label()
		_update_ally_order_label()


func select_mode(index: int) -> void:
	if _player == null or _target == null or _courses == null:
		return
	mode_index = posmod(index, MODE_NAMES.size())
	_active_mode_id = [
		"test_tracks", "deathmatch", "convoy", "green_sector", "ctf", "control_points",
	][mode_index]
	_mode_generation += 1
	_mission_finished = false
	mission_message = ""
	player_score = 0
	enemy_score = 0
	_deathmatch_scores.clear()
	_clear_battle()
	_combat_stats.clear()
	_convoy_phase = 0
	_generator_phase_elapsed = 0.0
	_reinforcement_timer = 0.0
	_reinforcement_wave = 0
	_juggernaut = null
	_ally_order_index = 0
	_mission_score = 0
	_convoy_enemy_respawns = 0
	_convoy_enemy_lives.clear()
	_convoy_stuck_timer = 0.0
	_convoy_last_alive_enemies = 0
	_convoy_repair_cooldown = 0.0
	_offline_fragment_positions.clear()
	_offline_fragments_collected = 0
	_offline_kills = 0
	_offline_required_kills = 5
	_offline_stage = 0
	_offline_scan_progress = [0.0, 0.0, 0.0]
	_offline_scan_complete = [false, false, false]
	_offline_companion = null
	_offline_support_ally = null
	_offline_castle_switch_progress = [0.0, 0.0, 0.0]
	_offline_castle_switch_complete = [false, false, false]
	_offline_disco_root = null
	_prepare_enemy_roster()
	match mode_index:
		0:
			_setup_test_tracks()
		1:
			_setup_deathmatch()
		2:
			_setup_convoy_ambush()
		3:
			_setup_offline_mission()
		4:
			_setup_capture_the_flag()
		5:
			_setup_control_points()


func start_configured_battle(mode_id: String, map_id: String, target_value: int) -> void:
	_active_mode_id = mode_id
	_selected_map = map_id
	_match_target = target_value
	match mode_id:
		"test_tracks":
			select_mode(0)
		"deathmatch":
			select_mode(1)
		"convoy":
			select_mode(2)
		"green_sector":
			select_mode(3)
		"ctf":
			select_mode(4)
		"control_points":
			select_mode(5)


func _setup_test_tracks() -> void:
	_courses.process_mode = Node.PROCESS_MODE_INHERIT
	var testing_courses := {"straight": 0, "circuit": 1, "obstacles": 2, "parkour_test": 5}
	_courses.select_course(int(testing_courses.get(_selected_map, 0)))
	var map_id := _courses.get_current_map_id()
	var player_spawn := _map_spawn_transform(map_id, 1, 0)
	var target_spawn := _map_spawn_transform(map_id, 2, 0)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(player_spawn)
	_register_combat_tank(_player, player_spawn)
	_prepare_tank_loadout(_player, "viking", 0, "smoky", 0)
	_target.player_control = false
	_target.controller_enabled = false
	_target.team_id = 2
	_target.combat_name = "TEST TARGET"
	_target.reset_combat_state(target_spawn)
	_register_combat_tank(_target, target_spawn)
	_prepare_tank_loadout(_target, "viking", 0, "smoky", 0)
	_add_status_billboard(_target)
	mission_message = "M changes course • G starts Deathmatch"


func _setup_deathmatch() -> void:
	if _selected_map not in ["steelworks", "parkour"]:
		_selected_map = "steelworks"
	_courses.select_course(5 if _selected_map == "parkour" else 3)
	var dm_spawns: Array[Vector3] = _courses.get_spawn_points(_selected_map, 0)
	var player_position := dm_spawns[0]
	var player_spawn := Transform3D(
		_spawn_basis_toward_center(player_position), _resolve_safe_spawn(player_position)
	)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(player_spawn)
	_register_combat_tank(_player, player_spawn)
	_deathmatch_scores[_player] = 0
	_configure_existing_bot(
		_target,
		"ARENA OPPONENT 01",
		2,
		Transform3D(
			_spawn_basis_toward_center(dm_spawns[1]),
			_resolve_safe_spawn(dm_spawns[1])
		),
		"viking",
		0,
		"smoky",
		0,
		"brawler",
		24.0
	)
	_target.team_id = 2
	_deathmatch_scores[_target] = 0
	for spawn_slot in range(2, 10):
		var team := spawn_slot + 1
		var bot := _spawn_bot(
			"ARENA OPPONENT %02d" % spawn_slot,
			team,
			dm_spawns[spawn_slot],
			"viking",
			spawn_slot % 3,
			"smoky",
			spawn_slot % 3,
			"brawler",
			25.0,
			-1.0 if spawn_slot % 2 == 0 else 1.0
		)
		_deathmatch_scores[bot] = 0
	if _selected_map == "parkour":
		_powerups.set_spawn_points([
			Vector3(-22, 0, 106), Vector3(22, 0, 62), Vector3(-18, 0, 12),
			Vector3(18, 0, -42), Vector3(-20, 0, -96), Vector3(20, 0, -142),
		])
		_powerups.start(Vector3.ZERO, Vector2(28.0, 150.0))
	else:
		_powerups.set_spawn_points([
			Vector3(-66, 0, -66), Vector3(66, 0, -66),
			Vector3(-66, 0, 66), Vector3(66, 0, 66),
			Vector3(-42, 0, 0), Vector3(42, 0, 0),
			Vector3(0, 0, -54), Vector3(0, 0, 54),
		])
		_powerups.start(Vector3.ZERO, Vector2(70.0, 70.0))
	_match_target = clampi(_match_target, 3, 50)
	mission_message = "FIRST TO %d ELIMINATIONS WINS" % _match_target


func _setup_capture_the_flag() -> void:
	_selected_map = "twin_bridges"
	_courses.select_course(7)
	_match_target = clampi(_match_target, 1, 15)
	var blue_spawn := _map_spawn_transform("twin_bridges", 1, 0)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(blue_spawn)
	_register_combat_tank(_player, blue_spawn)
	_configure_existing_bot(
		_target, "RED OPPONENT 01", 2,
		_map_spawn_transform("twin_bridges", 2, 0),
		"viking", 2, "thunder", 1, "brawler", 28.0
	)
	var blue_team: Array[TankController] = [_player]
	var red_team: Array[TankController] = [_target]
	var blue_specs := [
		["BLUE ANCHOR", "mammoth", 1, "smoky", 2, "brawler", 25.0],
		["FLAG TAXI", "wasp", 2, "twins", 1, "flanker", 19.0],
		["BRIDGE INSPECTOR", "viking", 1, "railgun", 1, "sniper", 48.0],
		["BLUE SPLASH", "viking", 0, "thunder", 1, "brawler", 28.0],
		["FAST RETURN", "wasp", 1, "firebird", 0, "flanker", 15.0],
	]
	for slot in range(1, 6):
		var spec: Array = blue_specs[slot - 1]
		blue_team.append(_spawn_bot(
			String(spec[0]), 1, _map_spawn("twin_bridges", 1, slot),
			String(spec[1]), int(spec[2]), String(spec[3]), int(spec[4]),
			String(spec[5]), float(spec[6]), -1.0 if slot % 2 == 0 else 1.0
		))
		red_team.append(_spawn_bot(
			"RED OPPONENT %02d" % (slot + 1), 2,
			_map_spawn("twin_bridges", 2, slot),
			"viking", slot % 3, "smoky", slot % 3,
			"brawler", 25.0, -1.0 if slot % 2 == 1 else 1.0
		))
	_objective_mode = TeamObjectiveController.new()
	_objective_mode.name = "CaptureTheFlagRules"
	get_parent().add_child(_objective_mode)
	_objective_mode.match_finished.connect(_on_objective_match_finished)
	_objective_mode.configure("ctf", _match_target, blue_team, red_team)
	_powerups.set_spawn_points([
		Vector3(-46, 0, 0), Vector3(46, 0, 0),
		Vector3(-70, 0, -44), Vector3(70, 0, 44),
		Vector3(-30, 0, 66), Vector3(30, 0, -66),
		Vector3(-72, 0, 66), Vector3(72, 0, -66),
	])
	_powerups.start(Vector3.ZERO, Vector2(80.0, 98.0))
	mission_message = "STEAL THE ENEMY FLAG • F DROPS YOUR FLAG • FIRST TO %d" % _match_target


func _setup_control_points() -> void:
	_selected_map = "triad_foundry"
	_courses.select_course(8)
	_match_target = clampi(_match_target, 100, 2000)
	var blue_spawn := _map_spawn_transform("triad_foundry", 1, 0)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(blue_spawn)
	_register_combat_tank(_player, blue_spawn)
	_configure_existing_bot(
		_target, "RED OPPONENT 01", 2,
		_map_spawn_transform("triad_foundry", 2, 0),
		"mammoth", 1, "thunder", 1, "brawler", 27.0
	)
	var blue_team: Array[TankController] = [_player]
	var red_team: Array[TankController] = [_target]
	var blue_specs := [
		["POINT A JANITOR", "viking", 1, "twins", 1, "brawler", 23.0],
		["SHIFT SUPERVISOR", "mammoth", 1, "smoky", 2, "brawler", 26.0],
		["OVERTIME MOSQUITO", "wasp", 2, "firebird", 1, "flanker", 16.0],
		["FOUNDRY RAIL", "viking", 0, "railgun", 1, "sniper", 48.0],
		["POINT RUNNER", "wasp", 1, "thunder", 0, "flanker", 27.0],
	]
	for slot in range(1, 6):
		var spec: Array = blue_specs[slot - 1]
		blue_team.append(_spawn_bot(
			String(spec[0]), 1, _map_spawn("triad_foundry", 1, slot),
			String(spec[1]), int(spec[2]), String(spec[3]), int(spec[4]),
			String(spec[5]), float(spec[6]), -1.0 if slot % 2 == 0 else 1.0
		))
		red_team.append(_spawn_bot(
			"RED OPPONENT %02d" % (slot + 1), 2,
			_map_spawn("triad_foundry", 2, slot),
			"viking", slot % 3, "smoky", slot % 3,
			"brawler", 25.0, -1.0 if slot % 2 == 1 else 1.0
		))
	_objective_mode = TeamObjectiveController.new()
	_objective_mode.name = "ControlPointRules"
	get_parent().add_child(_objective_mode)
	_objective_mode.match_finished.connect(_on_objective_match_finished)
	_objective_mode.configure("control_points", _match_target, blue_team, red_team)
	_powerups.set_spawn_points([
		Vector3(-58, 0, -34), Vector3(-58, 0, 34),
		Vector3(0, 0, -46), Vector3(0, 0, 46),
		Vector3(58, 0, -34), Vector3(58, 0, 34),
		Vector3(-88, 0, 0), Vector3(88, 0, 0),
	])
	_powerups.start(Vector3.ZERO, Vector2(96.0, 66.0))
	mission_message = "CAPTURE A, B AND C • HOLD POINTS TO REACH %d" % _match_target


func _on_objective_match_finished(winner_team: int, message: String) -> void:
	_finish_mission(winner_team == 1, message)


func _setup_convoy_ambush() -> void:
	_selected_map = "reactor_canyon"
	_courses.select_course(4)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	_player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(-5, 0.15, 145)))
	_register_combat_tank(_player, Transform3D(Basis.IDENTITY, Vector3(-5, 0.15, 145)))
	_configure_existing_bot(
		_target,
		"BUTOIUL ATOMIC",
		1,
		Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 137)),
		"mammoth",
		2,
		"smoky",
		2,
		"convoy",
		20.0
	)
	_convoy = _target
	_convoy.collision_mask = 1
	var convoy_ai := _convoy.get_node("CombatAI") as CombatBotController
	convoy_ai.set_waypoints([
		Vector3(0, 0.15, 108), Vector3(0, 0.15, 82), Vector3(0, 0.15, 56)
	])
	_add_reactor_beacon(_convoy)
	_ally = _spawn_bot("DORU MECANICU'", 1, Vector3(7, 0.15, 143), "viking", 2, "twins", 2, "escort", 25.0)
	var ally_ai := _ally.get_node("CombatAI") as CombatBotController
	ally_ai.follow_target = _player
	ally_ai.escort_slot_side = 1.0
	ally_ai.set_escort_order("follow")
	_engineer = _spawn_bot("GABI CU CHEIA", 1, Vector3(-10, 0.15, 140), "wasp", 1, "smoky", 1, "escort", 20.0)
	var engineer_ai := _engineer.get_node("CombatAI") as CombatBotController
	engineer_ai.follow_target = _player
	engineer_ai.escort_slot_side = -1.0
	engineer_ai.set_escort_order("follow")
	# Two readable opening threats; later waves bring the heavier M2/sniper mix.
	_spawn_bot("COSTEL THE LOOKOUT", 2, Vector3(-24, 0.15, 104), "wasp", 1, "firebird", 1, "flanker", 15.0, -1.0)
	_spawn_bot("MARCEL CU M2", 2, Vector3(24, 0.15, 82), "viking", 2, "twins", 2, "brawler", 23.0)
	_powerups.set_spawn_points([
		Vector3(-24, 0, 115), Vector3(24, 0, 88), Vector3(0, 0, 55),
		Vector3(-24, 0, 18), Vector3(24, 0, -22), Vector3(-24, 0, -70),
		Vector3(24, 0, -105), Vector3(0, 0, -137),
	])
	_powerups.start(Vector3.ZERO, Vector2(30.0, 145.0))
	_generator_phase_elapsed = 0.0
	_reinforcement_timer = 10.0
	_reinforcement_wave = 0
	_convoy_previous_position = _convoy.global_position
	mission_message = "PHASE 1/4 • NORTH ESCORT 70s • TWO-TANK CONTACT • J: FOLLOW"
	_play_radio(
		"DORU MECANICU'",
		"Reactor is moving. Try not to scratch the paint.",
		"res://assets/local_generated/audio/voice/doru_start.wav"
	)


func _setup_offline_mission() -> void:
	_selected_map = "green_sector"
	_courses.select_course(6)
	_player.team_id = 1
	_player.combat_name = "TRANOS420"
	var player_spawn := _map_spawn_transform("green_sector", 1, 0)
	_player.reset_combat_state(player_spawn)
	_register_combat_tank(_player, player_spawn)
	_configure_existing_bot(
		_target,
		"PORTARU' DIN NORD",
		2,
		_map_spawn_transform("green_sector", 2, 0),
		"viking",
		1,
		"smoky",
		1,
		"brawler",
		25.0
	)
	_spawn_bot(
		"NORTH CAMP PATROL", 2, _map_spawn("green_sector", 2, 1),
		"wasp", 0, "twins", 1, "flanker", 20.0, -1.0
	)
	_offline_companion = _spawn_bot(
		"RANGER LIA", 1, _map_spawn("green_sector", 1, 1),
		"wasp", 1, "smoky", 1, "escort", 23.0
	)
	var lia_ai := _offline_companion.get_node("CombatAI") as CombatBotController
	lia_ai.follow_target = _player
	lia_ai.escort_slot_side = 1.0
	lia_ai.set_escort_order("follow")
	_offline_stage = 0
	_offline_required_kills = 16
	_offline_fragment_positions = [
		Vector3(-108, 0.18, 90),
		Vector3(102, 0.18, 8),
		Vector3(-58, 0.18, -96),
	]
	for fragment_index in _offline_fragment_positions.size():
		var fragment := _create_signal_fragment(
			fragment_index, _offline_fragment_positions[fragment_index]
		)
		fragment.visible = fragment_index == 0
		_offline_fragment_visuals.append(fragment)
	_offline_extraction = _create_offline_extraction(Vector3(0, 0.08, -124))
	_offline_extraction.visible = false
	_powerups.set_spawn_points([
		Vector3(-32, 0, 112), Vector3(-108, 0, 78), Vector3(86, 0, 30),
		Vector3(108, 0, -18), Vector3(-54, 0, -78), Vector3(0, 0, -122),
	])
	_powerups.start(Vector3.ZERO, Vector2(132.0, 132.0))
	mission_message = "STAGE 1/6 • NORTH-WEST CAMP • LIA IS ON YOUR RIGHT • CLEAR 2 GUARDS"
	_play_radio(
		"CONTROL",
		"Lia found the trail and somebody left the forest Wi-Fi on. Clear the north-west camp.",
		"res://assets/local_generated/audio/voice/green_sector_start.wav"
	)


func _create_signal_fragment(index: int, position_value: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "SignalFragment%d" % (index + 1)
	root.position = position_value
	root.set_meta("fragment_index", index)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.14, 0.94, 1.0, 0.78)
	material.emission_enabled = true
	material.emission = Color(0.08, 0.76, 1.0)
	material.emission_energy_multiplier = 2.8
	var core := BoxMesh.new()
	core.size = Vector3(1.2, 1.8, 0.55)
	core.material = material
	var core_mesh := MeshInstance3D.new()
	core_mesh.mesh = core
	core_mesh.position.y = 1.05
	root.add_child(core_mesh)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.1
	ring.outer_radius = 1.25
	ring.rings = 24
	ring.ring_segments = 10
	ring.material = material
	var ring_mesh := MeshInstance3D.new()
	ring_mesh.mesh = ring
	ring_mesh.position.y = 0.12
	root.add_child(ring_mesh)
	var light := OmniLight3D.new()
	light.position.y = 1.1
	light.light_color = Color(0.12, 0.82, 1.0)
	light.light_energy = 1.7
	light.omni_range = 6.0
	light.shadow_enabled = false
	root.add_child(light)
	light.add_to_group(&"dynamic_weapon_lights")
	var label := Label3D.new()
	label.name = "FragmentLabel"
	label.text = "SIGNAL PART %d" % (index + 1)
	label.position.y = 2.7
	label.font_size = 42
	label.outline_size = 9
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(label)
	get_parent().add_child(root)
	return root


func _create_offline_extraction(position_value: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "OfflineExtraction"
	root.position = position_value
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.24, 1.0, 0.38, 0.60)
	material.emission_enabled = true
	material.emission = Color(0.12, 1.0, 0.28)
	material.emission_energy_multiplier = 2.0
	var disc := CylinderMesh.new()
	disc.top_radius = 7.0
	disc.bottom_radius = 7.0
	disc.height = 0.08
	disc.radial_segments = 48
	disc.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = disc
	root.add_child(mesh)
	var label := Label3D.new()
	label.text = "RELAY EXTRACTION"
	label.position.y = 1.0
	label.font_size = 48
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(label)
	get_parent().add_child(root)
	return root


func _process_offline_mission(delta: float = 0.0) -> void:
	if not is_instance_valid(_player) or not _player.is_alive:
		return
	_update_castle_disco(delta)
	var fragment_blocked := false
	for fragment_index in _offline_fragment_visuals.size():
		var fragment := _offline_fragment_visuals[fragment_index]
		if not is_instance_valid(fragment) or not fragment.visible:
			continue
		var planar_offset := _player.global_position - fragment.global_position
		planar_offset.y = 0.0
		if not _offline_scan_complete[fragment_index]:
			if planar_offset.length() <= 9.0:
				if absf(_player.get_speed_kph()) <= 12.0:
					_offline_scan_progress[fragment_index] = minf(
						_offline_scan_progress[fragment_index] + delta,
						OFFLINE_SCAN_DURATION
					)
					mission_message = "SIGNAL SCAN %d/3 • %.0f%% • STAY IN THE ZONE" % [
						fragment_index + 1,
						_offline_scan_progress[fragment_index] / OFFLINE_SCAN_DURATION * 100.0,
					]
				else:
					mission_message = "SCAN INTERRUPTED • SLOW DOWN BELOW 12 km/h"
			else:
				_offline_scan_progress[fragment_index] = maxf(
					_offline_scan_progress[fragment_index] - delta * 0.22, 0.0
				)
				mission_message = "FOLLOW THE TRAIL AND ENTER SCAN ZONE %d" % (
					fragment_index + 1
				)
			_update_offline_scan_visual(fragment_index)
			if _offline_scan_progress[fragment_index] >= OFFLINE_SCAN_DURATION:
				_offline_scan_complete[fragment_index] = true
				var reward_kinds: Array[String] = [
					"double_armor", "speed_boost", "double_damage",
				]
				var reward_kind: String = reward_kinds[fragment_index]
				_powerups.spawn_at(
					reward_kind,
					fragment.global_position + Vector3.UP * 9.5 + Vector3(4.0, 0.0, 0.0)
				)
				var scan_lines: Array[String] = [
					"Signal one triangulated. Armor supply inbound; clear the guard.",
					"Signal two locked. Speed supply inbound; expect a moving patrol.",
					"Signal three confirmed. Damage supply inbound; the castle is close.",
				]
				_play_radio(
					"CONTROL",
					scan_lines[fragment_index],
					"res://assets/local_generated/audio/voice/scan_%d.wav" % (fragment_index + 1)
				)
				_update_offline_scan_visual(fragment_index)
			else:
				fragment_blocked = true
				continue
		if planar_offset.length() > 4.2:
			continue
		var required_kills := int(OFFLINE_FRAGMENT_KILL_THRESHOLDS[fragment_index])
		if _offline_kills < required_kills:
			mission_message = "SIGNAL PART LOCATED • DESTROY %d MORE AREA GUARD(S)" % (
				required_kills - _offline_kills
			)
			fragment_blocked = true
			continue
		fragment.visible = false
		_offline_fragments_collected += 1
		_advance_offline_stage(fragment_index)
	if fragment_blocked:
		return
	if _offline_fragments_collected >= 3:
		if _offline_stage == 3:
			_process_castle_switches(delta)
			return
		if _offline_stage == 4:
			mission_message = "STAGE 5/6 • CASTLE WARDEN • KEEP MOVING AND FIGHT WITH MIRCEA • %d/%d" % [
				_offline_kills, _offline_required_kills,
			]
			return
		if _offline_stage == 5 and _offline_kills >= _offline_required_kills:
			_offline_stage = 6
			_powerups.spawn_at("repair_kit", _player.global_position + Vector3(4.0, 9.5, 0.0))
			_play_radio(
				"CONTROL",
				"The royal audit is over. Drive to extraction before they invent another form.",
				"res://assets/local_generated/audio/voice/relay_boss_down.wav"
			)
		if _offline_stage >= 5:
			if _offline_kills < _offline_required_kills:
				mission_message = "STAGE 6/6 • ROYAL TAX AUDIT • CLEAR %d PAPERWORK ENFORCER(S)" % (
					_offline_required_kills - _offline_kills
				)
				return
			if is_instance_valid(_offline_extraction):
				_offline_extraction.visible = true
				var extraction_offset := _player.global_position - _offline_extraction.global_position
				extraction_offset.y = 0.0
				if extraction_offset.length() <= 7.0:
					_play_radio(
						"CONTROL",
						"Signal restored. Green Sector is secure. Nice driving.",
						"res://assets/local_generated/audio/voice/mission_complete.wav"
					)
					_finish_mission(true, "LOST SIGNAL RESTORED • GREEN SECTOR SECURED")
					return
			mission_message = "ALL OBJECTIVES COMPLETE • DRIVE TO THE GREEN EXTRACTION RELAY"
			return
	match _offline_stage:
		0:
			mission_message = "STAGE 1/6 • NORTH-WEST CAMP • GUARDS %d/2" % mini(_offline_kills, 2)
		1:
			mission_message = "STAGE 2/6 • EAST QUARRY • GUARDS %d/5 • FOLLOW THE DIRT TRAILS"
			mission_message = mission_message % mini(_offline_kills, 5)
		2:
			mission_message = "STAGE 3/6 • SOUTH BUNKER AND CASTLE WALLS • GUARDS %d/8"
			mission_message = mission_message % mini(_offline_kills, 8)


func _create_castle_switches() -> void:
	for switch_visual: Node3D in _offline_castle_switch_visuals:
		if is_instance_valid(switch_visual):
			switch_visual.queue_free()
	_offline_castle_switch_visuals.clear()
	var switch_data := [
		["HORN", "⚡", Color(1.0, 0.34, 0.12), Vector3(-26, 0.05, -94)],
		["DISCO", "◆", Color(0.54, 0.34, 1.0), Vector3(26, 0.05, -109)],
		["LOOT", "+", Color(0.22, 1.0, 0.48), Vector3(0, 0.05, -121)],
	]
	for switch_index in switch_data.size():
		var data: Array = switch_data[switch_index]
		var switch_color: Color = data[2]
		var switch_position: Vector3 = data[3]
		_offline_castle_switch_visuals.append(_create_castle_switch(
			switch_index,
			String(data[0]),
			String(data[1]),
			switch_color,
			switch_position
		))


func _create_castle_switch(
	index: int,
	label_text: String,
	glyph: String,
	color: Color,
	position_value: Vector3
) -> Node3D:
	var root := Node3D.new()
	root.name = "CastleSwitch%d" % (index + 1)
	root.position = position_value
	root.set_meta("switch_index", index)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color.r * 0.34, color.g * 0.34, color.b * 0.34, 1.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.3
	var pad := CylinderMesh.new()
	pad.top_radius = 2.4
	pad.bottom_radius = 2.6
	pad.height = 0.18
	pad.radial_segments = 32
	pad.material = material
	var pad_mesh := MeshInstance3D.new()
	pad_mesh.mesh = pad
	root.add_child(pad_mesh)
	var icon := Label3D.new()
	icon.name = "SwitchLabel"
	icon.text = "%s\n%s" % [glyph, label_text]
	icon.position.y = 1.25
	icon.font_size = 58
	icon.outline_size = 11
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.modulate = color
	root.add_child(icon)
	var light := OmniLight3D.new()
	light.position.y = 0.8
	light.light_color = color
	light.light_energy = 1.45
	light.omni_range = 6.5
	light.shadow_enabled = false
	root.add_child(light)
	light.add_to_group(&"dynamic_weapon_lights")
	get_parent().add_child(root)
	return root


func _process_castle_switches(delta: float) -> void:
	var active_count := 0
	var scanning_switch := false
	for switch_index in _offline_castle_switch_visuals.size():
		if _offline_castle_switch_complete[switch_index]:
			active_count += 1
			continue
		var switch_visual := _offline_castle_switch_visuals[switch_index]
		if not is_instance_valid(switch_visual):
			continue
		var offset := _player.global_position - switch_visual.global_position
		offset.y = 0.0
		if offset.length() <= 5.2 and absf(_player.get_speed_kph()) <= 14.0:
			scanning_switch = true
			_offline_castle_switch_progress[switch_index] = minf(
				_offline_castle_switch_progress[switch_index] + delta,
				CASTLE_SWITCH_DURATION
			)
			mission_message = "CASTLE SWITCH %d/3 • HOLD POSITION %.0f%%" % [
				switch_index + 1,
				_offline_castle_switch_progress[switch_index] / CASTLE_SWITCH_DURATION * 100.0,
			]
		else:
			_offline_castle_switch_progress[switch_index] = maxf(
				_offline_castle_switch_progress[switch_index] - delta * 0.35,
				0.0
			)
		if _offline_castle_switch_progress[switch_index] >= CASTLE_SWITCH_DURATION:
			_offline_castle_switch_complete[switch_index] = true
			_activate_castle_switch(switch_index)
			active_count += 1
	if not scanning_switch:
		mission_message = "STAGE 4/6 • EXPLORE THE OPEN CASTLE • CONTROL SWITCHES %d/3" % active_count


func _activate_castle_switch(index: int) -> void:
	if index < 0 or index >= _offline_castle_switch_visuals.size():
		return
	var switch_visual := _offline_castle_switch_visuals[index]
	var label := switch_visual.get_node_or_null("SwitchLabel") as Label3D
	if label != null:
		label.text = "✓"
		label.modulate = Color(0.40, 1.0, 0.56)
	match index:
		0:
			_powerups.spawn_at("repair_kit", Vector3(-19, 9.5, -99))
			_spawn_bot("SIR HONKS-A-LOT", 2, Vector3(-19, 0.15, -111), "viking", 1, "thunder", 1, "brawler", 25.0)
			_play_radio(
				"SCOUT MIRCEA",
				"You pressed the horn switch. Every guard now knows we are here. Excellent.",
				"res://assets/local_generated/audio/voice/castle_switch_one.wav"
			)
		1:
			_create_castle_disco()
			_powerups.spawn_at("double_armor", Vector3(20, 9.5, -105))
			_powerups.spawn_at("speed_boost", Vector3(30, 9.5, -116))
			_spawn_bot("CASTLE DJ", 2, Vector3(19, 0.15, -123), "wasp", 2, "twins", 2, "flanker", 18.0, -1.0)
			_spawn_bot("BOUNCER M2", 2, Vector3(32, 0.15, -91), "viking", 2, "smoky", 2, "brawler", 23.0)
			_play_radio(
				"CONTROL",
				"Disco defence activated. I am disappointed, but the lights are impressive.",
				"res://assets/local_generated/audio/voice/castle_switch_two.wav"
			)
		2:
			_powerups.spawn_at("double_damage", Vector3(-7, 9.5, -119))
			_powerups.spawn_at("repair_kit", Vector3(7, 9.5, -119))
			_play_radio(
				"CONTROL",
				"Loot switch confirmed. Supplies inbound. The Warden is coming out.",
				"res://assets/local_generated/audio/voice/castle_switch_three.wav"
			)
	if not _offline_castle_switch_complete.has(false) and _offline_stage == 3:
		_offline_stage = 4
		var generation := _mode_generation
		get_tree().create_timer(2.8).timeout.connect(func() -> void:
			if generation == _mode_generation and not _mission_finished:
				_spawn_castle_warden()
		)


func _spawn_castle_warden() -> void:
	if is_instance_valid(_juggernaut):
		return
	_juggernaut = _spawn_bot(
		"CASTLE WARDEN", 2, Vector3(0, 0.15, -126),
		"mammoth", 2, "thunder", 2, "brawler", 31.0
	)
	for supply_kind: String in ["double_damage", "double_armor", "speed_boost", "repair_kit"]:
		_juggernaut.activate_powerup(supply_kind, 90.0)
	_play_radio(
		"CONTROL",
		"Castle Warden incoming. Every supply is active. Stay mobile and use your ally.",
		"res://assets/local_generated/audio/voice/castle_warden.wav"
	)


func _begin_castle_afterparty() -> void:
	if _offline_stage != 5:
		return
	_powerups.spawn_at("repair_kit", Vector3(0, 9.5, -108))
	_powerups.spawn_at("double_armor", Vector3(-13, 9.5, -116))
	_spawn_bot("ROYAL TAX COLLECTOR", 2, Vector3(-28, 0.15, -104), "mammoth", 1, "thunder", 1, "brawler", 27.0)
	_spawn_bot("PALACE ACCOUNTANT", 2, Vector3(27, 0.15, -118), "viking", 2, "railgun", 1, "sniper", 48.0)
	_spawn_bot("GOOSE MARSHAL", 2, Vector3(0, 0.15, -88), "wasp", 2, "twins", 2, "flanker", 17.0, -1.0)
	_spawn_bot("AUDIT INTERN", 2, Vector3(34, 0.15, -101), "viking", 0, "smoky", 0, "brawler", 24.0)
	_play_radio(
		"CONTROL",
		"Castle Warden down. Bad news: the royal tax office has arrived. Survive the audit, then extract.",
		"res://assets/local_generated/audio/voice/castle_afterparty.wav"
	)


func _create_castle_disco() -> void:
	if is_instance_valid(_offline_disco_root):
		return
	_offline_disco_root = Node3D.new()
	_offline_disco_root.name = "CastleDiscoDefence"
	_offline_disco_root.position = Vector3(0, 0, -108)
	_offline_disco_root.set_meta("phase", 0.0)
	get_parent().add_child(_offline_disco_root)
	var colors := [
		Color(1.0, 0.18, 0.35), Color(0.22, 0.64, 1.0),
		Color(0.62, 0.25, 1.0), Color(0.24, 1.0, 0.46),
	]
	for light_index in colors.size():
		var light := OmniLight3D.new()
		light.name = "DiscoLight%d" % light_index
		light.light_color = colors[light_index]
		light.light_energy = 2.1
		light.omni_range = 13.0
		light.shadow_enabled = false
		_offline_disco_root.add_child(light)
		light.add_to_group(&"dynamic_weapon_lights")


func _update_castle_disco(delta: float) -> void:
	if not is_instance_valid(_offline_disco_root):
		return
	var phase := float(_offline_disco_root.get_meta("phase", 0.0)) + delta
	_offline_disco_root.set_meta("phase", phase)
	var light_index := 0
	for child: Node in _offline_disco_root.get_children():
		var light := child as OmniLight3D
		if light == null:
			continue
		var angle := phase * (0.72 + light_index * 0.07) + float(light_index) * TAU / 4.0
		light.position = Vector3(cos(angle) * 19.0, 3.8, sin(angle) * 19.0)
		light.light_energy = 1.55 + sin(phase * 4.2 + light_index) * 0.55
		light_index += 1


func _update_offline_scan_visual(index: int) -> void:
	if index < 0 or index >= _offline_fragment_visuals.size():
		return
	var fragment := _offline_fragment_visuals[index]
	if not is_instance_valid(fragment):
		return
	var label := fragment.get_node_or_null("FragmentLabel") as Label3D
	if label == null:
		return
	if _offline_scan_complete[index]:
		label.text = "SIGNAL PART %d • SCAN COMPLETE" % (index + 1)
		label.modulate = Color(0.40, 1.0, 0.56)
	else:
		label.text = "SIGNAL PART %d • SCAN %.0f%%" % [
			index + 1,
			_offline_scan_progress[index] / OFFLINE_SCAN_DURATION * 100.0,
		]


func _advance_offline_stage(fragment_index: int) -> void:
	_offline_stage = fragment_index + 1
	var repair_position := _offline_fragment_positions[fragment_index] + Vector3.UP * 9.5
	_powerups.spawn_at("repair_kit", repair_position)
	match _offline_stage:
		1:
			_offline_fragment_visuals[1].visible = true
			_offline_support_ally = _spawn_bot(
				"SCOUT MIRCEA", 1, Vector3(-96, 0.15, 82),
				"viking", 1, "twins", 1, "escort", 24.0
			)
			var companion_ai := _offline_support_ally.get_node("CombatAI") as CombatBotController
			companion_ai.follow_target = _player
			companion_ai.escort_slot_side = -1.0
			companion_ai.set_escort_order("follow")
			_spawn_bot("TWINS BOAR", 2, Vector3(84, 0.15, 28), "wasp", 1, "twins", 2, "flanker", 18.0, -1.0)
			_spawn_bot("QUARRY GUARD", 2, Vector3(114, 0.15, -5), "viking", 2, "smoky", 2, "brawler", 24.0)
			_spawn_bot("QUARRY OVERWATCH", 2, Vector3(88, 0.15, -28), "mammoth", 0, "thunder", 0, "sniper", 34.0)
			_play_radio(
				"SCOUT MIRCEA",
				"You found me. I will cover your left side all the way to the castle.",
				"res://assets/local_generated/audio/voice/companion_found.wav"
			)
		2:
			_offline_fragment_visuals[2].visible = true
			_spawn_bot("RAILGUN RANGER", 2, Vector3(-38, 0.15, -74), "mammoth", 1, "railgun", 2, "sniper", 54.0)
			_spawn_bot("FOREST MOSQUITO", 2, Vector3(-82, 0.15, -92), "wasp", 2, "firebird", 2, "flanker", 16.0, 1.0)
			_spawn_bot("BUNKER RUNNER", 2, Vector3(-20, 0.15, -112), "viking", 1, "twins", 1, "flanker", 22.0, -1.0)
			_play_radio(
				"CONTROL",
				"Second part online. Repair first, then search the south-west bunker.",
				"res://assets/local_generated/audio/voice/fragment_found_second.wav"
			)
		3:
			_courses.set_green_sector_castle_gate_open(true)
			_create_castle_switches()
			_play_radio(
				"CONTROL",
				"The gate is open. Find the three ridiculous control switches inside.",
				"res://assets/local_generated/audio/voice/castle_open.wav"
			)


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
		_finish_mission(false, "THE REACTOR CONVOY WAS DESTROYED")
		return
	_generator_phase_elapsed += delta
	_update_convoy_repair_seek(delta)
	_update_simple_convoy_reinforcements(delta)
	var duration: float = CONVOY_PHASE_DURATIONS[mini(_convoy_phase, 3)]
	var remaining := maxf(duration - _generator_phase_elapsed, 0.0)
	match _convoy_phase:
		0:
			_keep_convoy_moving(delta)
			if _convoy.global_position.z <= 58.0:
				_set_convoy_hold(true)
			if _generator_phase_elapsed >= duration and _convoy.global_position.z <= 60.0:
				_convoy_phase = 1
				_generator_phase_elapsed = 0.0
				_set_convoy_hold(true)
				_powerups.spawn_at("double_armor", Vector3(0, 9.5, 51))
				_spawn_bot(
					"SERVICE BREAKER", 2, Vector3(-31, 0.15, 45),
					"mammoth", 2, "railgun", 2, "sniper", 54.0, -1.0
				)
				_play_radio(
					"DORU MECANICU'",
					"Heavy contact at the service point. Hold both shoulders.",
					"res://assets/local_generated/audio/voice/service_contact.wav"
				)
				mission_message = "STAGE 2/4 • DEFEND THE SERVICE POINT FOR 90s"
			else:
				mission_message = "STAGE 1/4 • NORTH ESCORT • %.0fs" % remaining
		1:
			_set_convoy_hold(true)
			mission_message = "STAGE 2/4 • SERVICE REACTOR • %.0fs" % remaining
			if _generator_phase_elapsed >= duration:
				_convoy_phase = 2
				_generator_phase_elapsed = 0.0
				_set_convoy_hold(false)
				var convoy_ai := _convoy.get_node_or_null("CombatAI") as CombatBotController
				if convoy_ai != null:
					convoy_ai.set_waypoints([
						Vector3(0, 0.15, 18), Vector3(0, 0.15, -22),
						Vector3(0, 0.15, -54), Vector3(0, 0.15, -84),
					])
				_powerups.spawn_at("repair_kit", Vector3(23, 9.5, 8))
				_spawn_bot(
					"SOUTH HUNTER", 2, Vector3(30, 0.15, 4),
					"viking", 2, "smoky", 2, "brawler", 26.0, 1.0
				)
		2:
			_keep_convoy_moving(delta)
			if _convoy.global_position.z <= -82.0:
				_set_convoy_hold(true)
			mission_message = "STAGE 3/4 • SOUTH ESCORT • %.0fs" % remaining
			if _generator_phase_elapsed >= duration and _convoy.global_position.z <= -80.0:
				_convoy_phase = 3
				_generator_phase_elapsed = 0.0
				_set_convoy_hold(true)
				_powerups.spawn_at("double_damage", Vector3(-22, 9.5, -92))
				_spawn_bot(
					"EXTRACTION JUGGERNAUT", 2, Vector3(0, 0.15, -118),
					"mammoth", 2, "railgun", 2, "brawler", 32.0
				)
		3:
			_set_convoy_hold(true)
			mission_message = "STAGE 4/4 • DEFEND EXTRACTION • %.0fs" % remaining
			if _generator_phase_elapsed >= duration:
				var health_ratio := _convoy.current_health / maxf(_convoy.handling.maximum_health, 1.0)
				_mission_score = roundi(3000.0 + health_ratio * 3000.0)
				_finish_mission(true, "REACTOR EXTRACTED • SCORE %d" % _mission_score)


func _update_convoy_repair_seek(delta: float) -> void:
	if not is_instance_valid(_convoy) or not _convoy.is_alive or _powerups == null:
		return
	_convoy_repair_cooldown = maxf(_convoy_repair_cooldown - delta, 0.0)
	var convoy_ai := _convoy.get_node_or_null("CombatAI") as CombatBotController
	if convoy_ai == null:
		return
	if _convoy.get_active_powerups().has("repair_kit"):
		convoy_ai.clear_temporary_goal()
		return
	var health_ratio := _convoy.current_health / maxf(_convoy.handling.maximum_health, 1.0)
	if health_ratio > 0.72:
		convoy_ai.clear_temporary_goal()
		return
	var closest_repair: PowerupPickup
	var closest_distance := INF
	for child: Node in _powerups.get_children():
		var pickup := child as PowerupPickup
		if pickup == null or pickup.kind != "repair_kit" or pickup._collected:
			continue
		var distance := _convoy.global_position.distance_to(pickup.global_position)
		if distance < closest_distance and distance <= 58.0:
			closest_repair = pickup
			closest_distance = distance
	if closest_repair == null and _convoy_repair_cooldown <= 0.0:
		var forward := -_convoy.global_basis.z.normalized()
		var drop_position := _convoy.global_position + forward * 12.0
		drop_position.x = clampf(drop_position.x, -18.0, 18.0)
		drop_position.y = 9.5
		closest_repair = _powerups.spawn_at("repair_kit", drop_position)
		_convoy_repair_cooldown = 32.0
		_play_radio(
			"GABI CU CHEIA",
			"Reactor damaged. Repair crate ahead; it will pick it up.",
			"res://assets/local_generated/audio/voice/reactor_repair.wav"
		)
	if closest_repair != null:
		var repair_goal := closest_repair.global_position
		repair_goal.y = 0.15
		convoy_ai.set_temporary_goal(repair_goal)


func _update_simple_convoy_reinforcements(delta: float) -> void:
	var alive_enemies := 0
	for tank: TankController in _spawned_tanks:
		if is_instance_valid(tank) and tank.team_id == 2 and tank.is_alive:
			alive_enemies += 1
	if alive_enemies == 0 and _convoy_last_alive_enemies > 0:
		_set_convoy_guard_scan(true)
		_play_radio(
			"GABI CU CHEIA",
			"Road is clear. Please stop shooting the scenery.",
			"res://assets/local_generated/audio/voice/road_clear.wav"
		)
	elif alive_enemies > 0:
		_set_convoy_guard_scan(false)
	_convoy_last_alive_enemies = alive_enemies
	_reinforcement_timer -= delta
	if _reinforcement_timer > 0.0:
		return
	if alive_enemies >= 5:
		_reinforcement_timer = 6.0
		return
	_reinforcement_wave += 1
	_reinforcement_timer = maxf(12.0, 16.5 - float(_reinforcement_wave) * 0.32)
	var side := -1.0 if _reinforcement_wave % 2 == 0 else 1.0
	var spawn_z := clampf(_convoy.global_position.z - 30.0, -132.0, 112.0)
	var modification := 2 if _reinforcement_wave > 1 else 1
	var ambush_name := "AMBUSH %02d" % _reinforcement_wave
	var ambush_weapon := "twins" if _reinforcement_wave % 2 == 0 else "smoky"
	if _reinforcement_wave % 5 == 0:
		ambush_name = "PAPERWORK PATROL %02d" % _reinforcement_wave
		ambush_weapon = "thunder"
	elif _reinforcement_wave % 7 == 0:
		ambush_name = "WARRANTY VOIDER %02d" % _reinforcement_wave
		ambush_weapon = "firebird"
	_spawn_bot(
		ambush_name,
		2,
		Vector3(side * 25.0, 0.15, spawn_z),
		"wasp" if _reinforcement_wave % 3 == 0 else "viking",
		modification,
		ambush_weapon,
		modification,
		"flanker" if _reinforcement_wave % 2 == 0 else "brawler",
		20.0,
		side
	)
	# Every second contact is a two-angle ambush. The opening stays readable, but
	# long empty stretches are gone and the reactor must actually be defended.
	if _reinforcement_wave % 2 == 0 and alive_enemies <= 3:
		_spawn_bot(
			"RIDGE SNIPER %02d" % _reinforcement_wave,
			2,
			Vector3(-side * 34.0, 0.15, clampf(spawn_z - 18.0, -138.0, 105.0)),
			"mammoth",
			2,
			"railgun",
			2,
			"sniper",
			58.0,
			-side
		)
	if _reinforcement_wave % 2 == 0:
		_play_radio(
			"DORU MECANICU'",
			"More tanks incoming. Now the fun part starts.",
			"res://assets/local_generated/audio/voice/ambush_wave.wav"
		)
	else:
		_play_radio(
			"GABI CU CHEIA",
			"Contact on the right. This one is mine.",
			"res://assets/local_generated/audio/voice/right_contact.wav"
		)


func _set_convoy_guard_scan(enabled: bool) -> void:
	for friendly: TankController in [_convoy, _ally, _engineer]:
		if not is_instance_valid(friendly) or not friendly.is_alive:
			continue
		var ai := friendly.get_node_or_null("CombatAI") as CombatBotController
		if ai != null:
			ai.set_guard_mode(enabled)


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


func _prepare_enemy_roster() -> void:
	_recent_enemy_names = _current_enemy_names.duplicate()
	_current_enemy_names.clear()
	_enemy_roster_indices.clear()
	for index in ENEMY_ROSTER.size():
		var roster_name := String((ENEMY_ROSTER[index] as Dictionary)["name"])
		if roster_name not in _recent_enemy_names:
			_enemy_roster_indices.append(index)
	_enemy_roster_indices.shuffle()
	# A very long Green Sector run can exhaust the fresh half of the roster. Add
	# the remaining identities only after all never-used-this-match entries.
	for index in ENEMY_ROSTER.size():
		if index not in _enemy_roster_indices:
			_enemy_roster_indices.append(index)
	_enemy_roster_cursor = 0


func _next_enemy_persona() -> Dictionary:
	if _enemy_roster_indices.is_empty():
		_prepare_enemy_roster()
	if _enemy_roster_cursor >= _enemy_roster_indices.size():
		_enemy_roster_indices.shuffle()
		_enemy_roster_cursor = 0
	var roster_index := _enemy_roster_indices[_enemy_roster_cursor]
	_enemy_roster_cursor += 1
	var persona := (ENEMY_ROSTER[roster_index] as Dictionary).duplicate()
	_current_enemy_names.append(String(persona["name"]))
	return persona


func _keeps_story_identity(label: String) -> bool:
	return label in ["CASTLE WARDEN"]


func _map_spawn(map_id: String, team: int, slot: int) -> Vector3:
	if _courses != null and _courses.has_method("get_spawn_points"):
		var points: Array[Vector3] = _courses.get_spawn_points(map_id, team)
		if not points.is_empty():
			return points[posmod(slot, points.size())]
	return Vector3(0, 0.15, 0)


func _map_spawn_transform(map_id: String, team: int, slot: int) -> Transform3D:
	var position_value := _map_spawn(map_id, team, slot)
	return Transform3D(
		_spawn_basis_toward_center(position_value),
		_resolve_safe_spawn(position_value)
	)


func _spawn_basis_toward_center(position_value: Vector3) -> Basis:
	var direction := Vector3(-position_value.x, 0.0, -position_value.z)
	if direction.length_squared() < 0.01:
		return Basis.IDENTITY
	direction = direction.normalized()
	return Basis(Vector3.UP, atan2(-direction.x, -direction.z))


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
	var spec := _resolve_bot_spec(
		label, team, hull, hull_mod, weapon_name, weapon_mod, role, preferred_range
	)
	spawn_transform.origin = _resolve_safe_spawn(spawn_transform.origin)
	tank.player_control = false
	tank.controller_enabled = true
	tank.team_id = team
	tank.combat_name = String(spec["name"])
	_prepare_tank_loadout(
		tank, String(spec["hull"]), int(spec["hull_mod"]),
		String(spec["weapon"]), int(spec["weapon_mod"])
	)
	tank.reset_combat_state(spawn_transform)
	_attach_bot_ai(
		tank, String(spec["role"]), float(spec["range"]), String(spec["personality"])
	)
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
	var spec := _resolve_bot_spec(
		label, team, hull, hull_mod, weapon_name, weapon_mod, role, preferred_range
	)
	var tank := TANK_SCENE.instantiate() as TankController
	tank.name = String(spec["name"]).replace(" ", "").replace("'", "").replace("-", "")
	tank.player_control = false
	tank.controller_enabled = true
	tank.team_id = team
	tank.combat_name = String(spec["name"])
	get_parent().add_child(tank)
	var spawn_basis := (
		_spawn_basis_toward_center(position)
		if mode_index in [1, 4, 5]
		else Basis(Vector3.UP, PI if team == 2 else 0.0)
	)
	var spawn_transform := Transform3D(spawn_basis, _resolve_safe_spawn(position))
	_prepare_tank_loadout(
		tank, String(spec["hull"]), int(spec["hull_mod"]),
		String(spec["weapon"]), int(spec["weapon_mod"])
	)
	tank.reset_combat_state(spawn_transform)
	var ai := _attach_bot_ai(
		tank, String(spec["role"]), float(spec["range"]), String(spec["personality"])
	)
	ai.flank_sign = flank_sign
	_spawned_tanks.append(tank)
	_register_combat_tank(tank, spawn_transform)
	_add_status_billboard(tank)
	return tank


func _resolve_bot_spec(
	label: String,
	team: int,
	hull: String,
	hull_mod: int,
	weapon_name: String,
	weapon_mod: int,
	role: String,
	preferred_range: float
) -> Dictionary:
	if team != 1 and not _keeps_story_identity(label):
		return _next_enemy_persona()
	return {
		"name": label,
		"hull": hull,
		"hull_mod": hull_mod,
		"weapon": weapon_name,
		"weapon_mod": weapon_mod,
		"role": role,
		"range": preferred_range,
		"personality": "adaptive",
	}


func _resolve_safe_spawn(requested_position: Vector3) -> Vector3:
	var map_id := _active_spawn_map_id()
	var candidates: Array[Vector3] = [requested_position]
	for radius in [7.0, 12.0]:
		for attempt in 8:
			var angle := float(attempt) * TAU / 8.0
			candidates.append(
				requested_position + Vector3(cos(angle), 0.0, sin(angle)) * radius
			)
	if _courses != null and _courses.has_method("get_spawn_points"):
		var fallbacks: Array[Vector3] = _courses.get_spawn_points(map_id, 0)
		for fallback: Vector3 in fallbacks:
			candidates.append(fallback)
	if is_instance_valid(_player):
		var space := _player.get_world_3d().direct_space_state
		for candidate: Vector3 in candidates:
			var ground_query := PhysicsRayQueryParameters3D.create(
				candidate + Vector3.UP * 14.0,
				candidate - Vector3.UP * 18.0,
				1
			)
			var ground_hit := space.intersect_ray(ground_query)
			if ground_hit.is_empty():
				continue
			var ground_normal: Vector3 = ground_hit["normal"]
			if ground_normal.dot(Vector3.UP) < 0.52:
				continue
			var resolved: Vector3 = ground_hit["position"]
			resolved.y += 0.15
			if not _spawn_position_is_occupied(resolved):
				return resolved
	# Course construction and battle setup can happen in the same physics frame,
	# before new StaticBody3D nodes answer a raycast. In that narrow case only a
	# registered authored spawn may be used; arbitrary coordinates are rejected.
	if _courses != null and _courses.has_method("get_spawn_points"):
		var authored: Array[Vector3] = _courses.get_spawn_points(map_id, 0)
		for fallback: Vector3 in authored:
			if not _spawn_position_is_occupied(fallback):
				return fallback
	push_warning("No grounded spawn resolved for %s; using the map origin failsafe." % map_id)
	return Vector3(0, 0.15, 0)


func _active_spawn_map_id() -> String:
	if mode_index == 0 and _courses != null:
		return _courses.get_current_map_id()
	return String({
		3: "green_sector",
		4: "twin_bridges",
		5: "triad_foundry",
	}.get(mode_index, _selected_map))


func _spawn_position_is_occupied(position_value: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var existing_tank := node as TankController
		if (
			existing_tank == null
			or existing_tank.is_queued_for_deletion()
			or not existing_tank.is_alive
		):
			continue
		var planar := existing_tank.global_position - position_value
		planar.y = 0.0
		if planar.length() < 5.8:
			return true
	return false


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
	var paints := tank.get_node_or_null("PaintLoadout") as PaintLoadoutController
	if paints != null and not tank.player_control:
		paints.select_paint(posmod(int(tank.get_instance_id()), PaintLoadoutController.PAINT_PATHS.size()))


func _attach_bot_ai(
	tank: TankController,
	role: String,
	preferred_range: float,
	personality: String = "adaptive"
) -> CombatBotController:
	var existing := tank.get_node_or_null("CombatAI")
	if existing != null:
		tank.remove_child(existing)
		existing.queue_free()
	var ai := CombatBotController.new()
	ai.name = "CombatAI"
	ai.role = role
	ai.personality = personality
	ai.preferred_range = preferred_range
	ai.aggression = float({
		"sniper": 1.30,
		"flanker": 1.20,
		"brawler": 1.10,
		"escort": 1.16,
		"convoy": 0.82,
	}.get(role, 1.0))
	tank.add_child(ai)
	return ai


func _register_combat_tank(tank: TankController, spawn_transform: Transform3D) -> void:
	_respawn_transforms[tank] = spawn_transform
	_combat_stats[tank] = {"kills": 0, "deaths": 0}
	if mode_index == 2 and tank.team_id == 2:
		# Convoy keeps at most two active attackers. Defeated enemies leave the
		# field and the wave controller introduces a replacement later.
		_convoy_enemy_lives[tank] = 0
	if not tank.died.is_connected(_on_tank_died):
		tank.died.connect(_on_tank_died)


func _on_tank_died(victim: TankController, attacker: TankController) -> void:
	_spawn_death_explosion(victim, attacker)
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
		_deactivate_after_explosion(victim, 3.70)
		_schedule_respawn(victim, 4.80)
		return
	if mode_index == 1:
		if attacker != null and attacker != victim:
			var attacker_score := int(_deathmatch_scores.get(attacker, 0)) + 1
			_deathmatch_scores[attacker] = attacker_score
			player_score = int(_deathmatch_scores.get(_player, 0))
			enemy_score = _get_best_bot_score()
			if attacker_score >= _match_target:
				_finish_mission(
					attacker == _player,
					"DEATHMATCH WON — %d ELIMINATIONS" % _match_target
					if attacker == _player
					else "%s WON THE DEATHMATCH" % attacker.combat_name
				)
	elif mode_index == 2:
		if victim == _convoy:
			_deactivate_after_explosion(victim, 3.70)
			_finish_mission(false, "THE REACTOR CONVOY WAS DESTROYED")
			return
	elif mode_index == 3 and victim.team_id == 2:
		_offline_kills = mini(_offline_kills + 1, _offline_required_kills)
		if victim == _juggernaut:
			_offline_stage = 5
			_begin_castle_afterparty()
	elif mode_index in [4, 5] and is_instance_valid(_objective_mode):
		_objective_mode.notify_death(victim)
	_deactivate_after_explosion(victim, 3.70)
	if mode_index in [1, 4, 5]:
		_schedule_respawn(victim, 4.80 if victim == _player else 5.50)
	elif (
		victim == _player
		or victim == _ally
		or victim == _engineer
		or victim == _offline_companion
		or victim == _offline_support_ally
	):
		_schedule_respawn(victim, 4.80 if victim == _player else 5.50)
	elif victim.team_id == 2 and victim != _juggernaut:
		var lives_remaining := int(_convoy_enemy_lives.get(victim, 0))
		if lives_remaining > 0:
			_convoy_enemy_lives[victim] = lives_remaining - 1
			_schedule_respawn(victim, 6.0)
			_convoy_enemy_respawns += 1


func _spawn_death_explosion(victim: TankController, attacker: TankController = null) -> void:
	if victim == null:
		return
	var effect := TankDeathExplosion.new()
	get_parent().add_child(effect)
	effect.global_position = victim.global_position
	var weapon_impact := 2400.0
	var blast_direction := -victim.global_basis.z
	if is_instance_valid(attacker):
		blast_direction = victim.global_position - attacker.global_position
		var attacker_weapon := attacker.get_node_or_null(
			"SuspensionRig/TurretPivot/Weapon"
		) as HitscanWeapon
		if attacker_weapon != null and attacker_weapon.profile != null:
			weapon_impact = attacker_weapon.profile.impact_impulse
	victim.apply_death_blast(blast_direction, weapon_impact)


func _deactivate_after_explosion(tank: TankController, delay: float) -> void:
	var generation := _mode_generation
	# Hold the complete destroyed hull and turret on the field for two seconds.
	# Only then begin a smooth fade that keeps back/interior faces visible.
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if generation != _mode_generation or not is_instance_valid(tank) or tank.is_alive:
			return
		var visuals := tank.get_node_or_null("SuspensionRig/TankVisuals") as TankVisualAssembler
		if visuals == null:
			return
		var fade_tween := create_tween()
		fade_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		fade_tween.tween_method(visuals.set_death_fade, 0.0, 1.0, 1.60)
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
		else:
			spawn_transform = _get_map_respawn_transform(tank, _active_spawn_map_id())
		if tank == _player:
			var camera_rig := get_tree().get_first_node_in_group(&"player_camera_rig")
			if camera_rig != null and camera_rig.has_method("begin_respawn_transition_to"):
				camera_rig.call("begin_respawn_transition_to", spawn_transform, 1.35)
				get_tree().create_timer(1.35).timeout.connect(func() -> void:
					_finish_scheduled_respawn(tank, spawn_transform, generation)
				)
				return
		_finish_scheduled_respawn(tank, spawn_transform, generation)
	)


func _get_map_respawn_transform(tank: TankController, map_id: String) -> Transform3D:
	if _courses == null or not _courses.has_method("get_spawn_points"):
		return _respawn_transforms.get(tank, tank.global_transform)
	var points: Array[Vector3] = _courses.get_spawn_points(map_id, tank.team_id)
	if points.is_empty():
		return _respawn_transforms.get(tank, tank.global_transform)
	var stats: Dictionary = _combat_stats.get(tank, {"deaths": 0})
	var start_slot := posmod(int(stats.get("deaths", 0)) + int(tank.get_instance_id()), points.size())
	for offset in points.size():
		var candidate := points[posmod(start_slot + offset, points.size())]
		if not _spawn_position_is_occupied(candidate):
			var basis := _spawn_basis_toward_center(candidate)
			return Transform3D(basis, _resolve_safe_spawn(candidate))
	var fallback_basis := _spawn_basis_toward_center(points[start_slot])
	return Transform3D(fallback_basis, _resolve_safe_spawn(points[start_slot]))


func _finish_scheduled_respawn(
	tank: TankController,
	spawn_transform: Transform3D,
	generation: int
) -> void:
	if generation != _mode_generation or not is_instance_valid(tank) or _mission_finished:
		return
	tank.reset_combat_state(spawn_transform, 0.34)
	tank.begin_spawn_protection(2.0)
	if tank == _offline_companion or tank == _offline_support_ally:
		var companion_ai := tank.get_node_or_null("CombatAI") as CombatBotController
		if companion_ai != null:
			companion_ai.follow_target = _player
			companion_ai.set_escort_order("follow")
		return
	if tank == _ally or tank == _engineer:
		_apply_current_ally_order()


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
		clampf(_convoy.global_position.z - 28.0, -132.0, 112.0)
	)
	return Transform3D(basis, enemy_origin)


func _finish_mission(success: bool, message: String) -> void:
	if _mission_finished:
		return
	_mission_finished = true
	mission_message = ("✓ " if success else "✕ ") + message + "  •  G: BATTLE MENU"
	if _powerups != null:
		_powerups.enabled = false
	if mode_index == 2:
		_set_convoy_guard_scan(true)
		for friendly: TankController in [_convoy, _ally, _engineer]:
			if not is_instance_valid(friendly) or not friendly.is_alive:
				continue
			var ai := friendly.get_node_or_null("CombatAI") as CombatBotController
			if ai != null:
				ai.set_movement_locked(true)
	elif mode_index in [3, 6, 7]:
		for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
			var mission_tank := node as TankController
			if mission_tank == null or mission_tank.team_id != 1 or not mission_tank.is_alive:
				continue
			var mission_ai := mission_tank.get_node_or_null("CombatAI") as CombatBotController
			if mission_ai != null:
				mission_ai.set_movement_locked(true)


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
	if is_instance_valid(_objective_mode):
		_objective_mode.queue_free()
	_objective_mode = null
	for tank: TankController in _spawned_tanks:
		if is_instance_valid(tank):
			if tank.get_parent() != null:
				tank.get_parent().remove_child(tank)
			tank.queue_free()
	_spawned_tanks.clear()
	for fragment: Node3D in _offline_fragment_visuals:
		if is_instance_valid(fragment):
			fragment.queue_free()
	_offline_fragment_visuals.clear()
	for switch_visual: Node3D in _offline_castle_switch_visuals:
		if is_instance_valid(switch_visual):
			switch_visual.queue_free()
	_offline_castle_switch_visuals.clear()
	if is_instance_valid(_offline_disco_root):
		_offline_disco_root.queue_free()
	_offline_disco_root = null
	if is_instance_valid(_offline_extraction):
		_offline_extraction.queue_free()
	_offline_extraction = null
	for projectile: Node in get_parent().find_children("*", "PlasmaProjectile", true, false):
		projectile.queue_free()
	_respawn_transforms.clear()
	_convoy = null
	_ally = null
	_engineer = null
	_offline_companion = null
	_offline_support_ally = null
	_remove_ai(_target)
	_target.visible = true
	_target.freeze = false
	_target.collision_layer = 2
	_target.collision_mask = 3
	# Battle setup happens synchronously after this cleanup. Marking the two
	# persistent scene tanks inactive keeps their previous-map positions from
	# disqualifying the first authored spawn on the next map.
	_player.is_alive = false
	_target.is_alive = false
	if _radio_player != null:
		_radio_player.stop()
	if _radio_label != null:
		_radio_label.visible = false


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
		tank.remove_child(old)
		old.queue_free()
	var billboard := TankStatusBillboard.new()
	billboard.name = "StatusBillboard"
	tank.add_child(billboard)
	billboard.configure(tank)


func _create_radio_hud() -> void:
	var hud := get_node_or_null(hud_path) as CanvasLayer
	if hud == null:
		return
	_radio_label = Label.new()
	_radio_label.name = "BotRadioChatter"
	_radio_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_radio_label.position = Vector2(-390, -172)
	_radio_label.size = Vector2(780, 48)
	_radio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_radio_label.add_theme_font_size_override("font_size", 18)
	_radio_label.add_theme_color_override("font_color", Color(0.54, 1.0, 0.74))
	_radio_label.add_theme_color_override("font_outline_color", Color(0.01, 0.025, 0.018, 0.98))
	_radio_label.add_theme_constant_override("outline_size", 8)
	_radio_label.visible = false
	hud.add_child(_radio_label)
	_radio_player = AudioStreamPlayer.new()
	_radio_player.name = "BotVoiceOver"
	_radio_player.bus = &"Voice"
	_radio_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_radio_player.volume_db = 6.0
	add_child(_radio_player)


func _create_battle_menu() -> void:
	var hud := get_node_or_null(hud_path) as CanvasLayer
	if hud == null:
		return
	_battle_menu = BattleMenu.new()
	_battle_menu.name = "BattleSelectMenu"
	_battle_menu.launch_requested.connect(start_configured_battle)
	hud.add_child(_battle_menu)
	_battle_menu.call_deferred("show_menu")
	_gold_alert_label = Label.new()
	_gold_alert_label.name = "GoldBoxAlert"
	_gold_alert_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_gold_alert_label.position = Vector2(-410, 116)
	_gold_alert_label.size = Vector2(820, 72)
	_gold_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gold_alert_label.add_theme_font_size_override("font_size", 25)
	_gold_alert_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.18))
	_gold_alert_label.add_theme_color_override("font_outline_color", Color(0.08, 0.035, 0.0, 0.98))
	_gold_alert_label.add_theme_constant_override("outline_size", 10)
	_gold_alert_label.visible = false
	hud.add_child(_gold_alert_label)
	_gold_alert_audio = AudioStreamPlayer.new()
	_gold_alert_audio.name = "OriginalGoldBoxSiren"
	_gold_alert_audio.bus = &"SFX"
	_gold_alert_audio.process_mode = Node.PROCESS_MODE_ALWAYS
	_gold_alert_audio.stream = RuntimeAssets.load_mp3(
		"res://assets/local_generated/powerups/gold/gold_alarm.mp3"
	)
	add_child(_gold_alert_audio)
	if not _player.currency_changed.is_connected(_on_player_currency_changed):
		_player.currency_changed.connect(_on_player_currency_changed)


func _on_gold_box_alert(position_value: Vector3) -> void:
	if _gold_alert_label == null:
		return
	_gold_alert_label.text = "⚠ GOLD BOX INCOMING • 1%% DROP • %.0f m AWAY" % (
		_player.global_position.distance_to(position_value)
	)
	_gold_alert_label.visible = true
	_gold_alert_remaining = 7.0
	if _gold_alert_audio != null and _gold_alert_audio.stream != null:
		_gold_alert_audio.stop()
		_gold_alert_audio.play()


func _on_player_currency_changed(total: int, gained: int) -> void:
	if _gold_alert_label == null:
		return
	_gold_alert_label.text = "+%d CRYSTALS • WALLET %d • GARAGE COMING LATER" % [gained, total]
	_gold_alert_label.visible = true
	_gold_alert_remaining = 4.5


func _update_gold_alert(delta: float) -> void:
	if _gold_alert_label == null or not _gold_alert_label.visible:
		return
	_gold_alert_remaining = maxf(_gold_alert_remaining - delta, 0.0)
	if _gold_alert_remaining <= 0.0:
		_gold_alert_label.visible = false


func _play_radio(speaker: String, text_value: String, audio_path: String) -> void:
	if _radio_label != null:
		_radio_label.text = "RADIO • %s: %s" % [speaker, text_value]
		_radio_label.visible = true
		_radio_remaining = 4.4
	if _radio_player == null:
		return
	if audio_path.is_empty():
		return
	var radio_stream: AudioStream
	# AudioStreamWAV.load_from_file() does not reliably read a raw res:// file from
	# an embedded PCK. Parse the PCM payload explicitly so voice-over works in the
	# Windows build as well as in the editor.
	if audio_path.get_extension().to_lower() == "wav" and FileAccess.file_exists(audio_path):
		radio_stream = _load_pcm_voice(audio_path)
	elif ResourceLoader.exists(audio_path):
		radio_stream = load(audio_path) as AudioStream
	if radio_stream == null:
		push_warning("Voice-over stream could not be decoded: %s" % audio_path)
		return
	_radio_player.stop()
	_radio_player.stream = radio_stream
	_radio_player.volume_db = 6.0
	_radio_player.play()
	# Keep the exact subtitle visible for the complete spoken line.
	_radio_remaining = maxf(_radio_remaining, radio_stream.get_length() + 0.35)


func _load_pcm_voice(audio_path: String) -> AudioStreamWAV:
	var bytes := FileAccess.get_file_as_bytes(audio_path)
	if bytes.size() < 44:
		return null
	var cursor := 12
	var mix_rate := 44100
	var stereo := false
	var bits_per_sample := 16
	var data_offset := -1
	var data_size := 0
	while cursor + 8 <= bytes.size():
		var chunk_id := bytes.slice(cursor, cursor + 4).get_string_from_ascii()
		var chunk_size := _read_u32_le(bytes, cursor + 4)
		if chunk_id == "fmt " and chunk_size >= 16 and cursor + 24 <= bytes.size():
			stereo = _read_u16_le(bytes, cursor + 10) == 2
			mix_rate = _read_u32_le(bytes, cursor + 12)
			bits_per_sample = _read_u16_le(bytes, cursor + 22)
		elif chunk_id == "data":
			data_offset = cursor + 8
			data_size = mini(chunk_size, bytes.size() - data_offset)
			break
		cursor += 8 + chunk_size + posmod(chunk_size, 2)
	if data_offset < 0 or data_size <= 0 or bits_per_sample != 16:
		return null
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = stereo
	stream.data = bytes.slice(data_offset, data_offset + data_size)
	return stream


func _read_u16_le(bytes: PackedByteArray, offset: int) -> int:
	if offset < 0 or offset + 1 >= bytes.size():
		return 0
	return int(bytes[offset]) | (int(bytes[offset + 1]) << 8)


func _read_u32_le(bytes: PackedByteArray, offset: int) -> int:
	if offset < 0 or offset + 3 >= bytes.size():
		return 0
	return (
		int(bytes[offset])
		| (int(bytes[offset + 1]) << 8)
		| (int(bytes[offset + 2]) << 16)
		| (int(bytes[offset + 3]) << 24)
	)


func _update_radio(delta: float) -> void:
	if _radio_label == null or not _radio_label.visible:
		return
	_radio_remaining = maxf(_radio_remaining - delta, 0.0)
	if _radio_remaining <= 0.0:
		_radio_label.visible = false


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
	_scoreboard_panel.position = Vector2(-455, -238)
	_scoreboard_panel.size = Vector2(910, 476)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.026, 0.020, 0.94)
	style.border_color = Color(0.16, 0.28, 0.12, 0.96)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	_scoreboard_panel.add_theme_stylebox_override("panel", style)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 7)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 7)
	margin.add_theme_constant_override("margin_bottom", 7)
	_scoreboard_panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	margin.add_child(content)
	_scoreboard_title = Label.new()
	_scoreboard_title.text = MODE_NAMES[mode_index]
	_scoreboard_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scoreboard_title.add_theme_font_size_override("font_size", 22)
	_scoreboard_title.add_theme_color_override("font_color", Color(0.96, 0.98, 0.94))
	var title_style := StyleBoxFlat.new()
	title_style.bg_color = Color(0.04, 0.055, 0.045, 0.93)
	title_style.set_corner_radius_all(7)
	_scoreboard_title.add_theme_stylebox_override("normal", title_style)
	_scoreboard_title.custom_minimum_size.y = 42.0
	content.add_child(_scoreboard_title)
	_scoreboard_summary = Label.new()
	_scoreboard_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scoreboard_summary.add_theme_font_size_override("font_size", 13)
	_scoreboard_summary.add_theme_color_override("font_color", Color(0.62, 0.78, 0.58))
	content.add_child(_scoreboard_summary)
	var header := _create_scoreboard_row(true)
	content.add_child(header["root"] as Control)
	_set_scoreboard_row(header, SCOREBOARD_HEADINGS, true, false, true)
	var scroll := ScrollContainer.new()
	scroll.name = "ScoreboardScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_scoreboard_grid = VBoxContainer.new()
	_scoreboard_grid.name = "ScoreboardGrid"
	_scoreboard_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scoreboard_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scoreboard_grid.add_theme_constant_override("separation", 2)
	scroll.add_child(_scoreboard_grid)
	# Rows are allocated once while the scene loads. Holding TAB now performs no
	# add_child/remove_child/queue_free churn, even with a full 24-player table.
	for _row_index in SCOREBOARD_MAX_ROWS:
		var row := _create_scoreboard_row(false)
		(row["root"] as Control).visible = false
		_scoreboard_grid.add_child(row["root"] as Control)
		_scoreboard_rows.append(row)
	hud.add_child(_scoreboard_panel)
	_scoreboard_panel.visible = false


func _update_scoreboard() -> void:
	if _scoreboard_panel == null or _scoreboard_grid == null:
		return
	var should_show := Input.is_action_pressed(&"show_scoreboard")
	_scoreboard_panel.visible = should_show
	if not _scoreboard_panel.visible:
		_scoreboard_was_visible = false
		return
	if not _scoreboard_was_visible:
		_scoreboard_refresh_remaining = 0.0
	_scoreboard_was_visible = true
	_scoreboard_refresh_remaining -= get_process_delta_time()
	if _scoreboard_refresh_remaining > 0.0:
		return
	_scoreboard_refresh_remaining = 0.25
	if _scoreboard_title != null:
		_scoreboard_title.text = MODE_NAMES[mode_index]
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
	if _scoreboard_summary != null:
		_scoreboard_summary.text = "%d PLAYERS  •  pooled rows  •  update 4×/sec" % combatants.size()
	var shown_count := mini(combatants.size(), SCOREBOARD_MAX_ROWS)
	for row_index in SCOREBOARD_MAX_ROWS:
		var row: Dictionary = _scoreboard_rows[row_index]
		var row_root := row["root"] as Control
		row_root.visible = row_index < shown_count
		if row_index >= shown_count:
			continue
		var tank: TankController = combatants[row_index]
		var hulls := tank.get_node_or_null("HullLoadout") as HullLoadoutController
		var weapons := tank.get_node_or_null("Loadout") as TankLoadoutController
		var paints := tank.get_node_or_null("PaintLoadout") as PaintLoadoutController
		var stats: Dictionary = _combat_stats.get(tank, {})
		var hull_label := hulls.hull_name.to_upper() if hulls != null else "?"
		var weapon_label := weapons.weapon_name.to_upper() if weapons != null else "?"
		var kills := int(stats.get("kills", 0))
		var deaths := int(stats.get("deaths", 0))
		var ratio := float(kills) / float(maxi(deaths, 1))
		var row_color := Color(0.03, 0.12, 0.02) if tank.team_id == 1 else Color(0.11, 0.13, 0.055)
		if tank == _player:
			row_color = Color(0.16, 0.76, 0.08)
		var text_color := Color(0.96, 1.0, 0.93) if tank == _player else Color(0.86, 0.94, 0.80)
		var nickname := ("★ " if tank == _player else "✥ ") + tank.combat_name.left(24)
		var paint_label := (
			paints.current_profile.paint_id.to_upper()
			if paints != null and paints.current_profile != null
			else "NO PAINT"
		)
		var loadout_label := "%s M%d / %s M%d • %s" % [
			hull_label,
			hulls.modification if hulls != null else 0,
			weapon_label,
			weapons.modification if weapons != null else 0,
			paint_label,
		]
		_set_scoreboard_row(row, [
			nickname,
			loadout_label,
			str(kills),
			str(deaths),
			"%.2f" % ratio,
			"%d / %d" % [roundi(tank.current_health), roundi(tank.handling.maximum_health)],
		], false, tank == _player, tank.team_id == 1)


func _create_scoreboard_row(header: bool) -> Dictionary:
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 2)
	var labels: Array[Label] = []
	var styles: Array[StyleBoxFlat] = []
	for column in SCOREBOARD_HEADINGS.size():
		var cell := PanelContainer.new()
		var cell_style := StyleBoxFlat.new()
		cell_style.set_corner_radius_all(3)
		cell.add_theme_stylebox_override("panel", cell_style)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 13 if header else 14)
		label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.01, 0.75))
		label.add_theme_constant_override("outline_size", 2)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if column == 0 else HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size = Vector2(SCOREBOARD_WIDTHS[column], 25.0)
		cell.add_child(label)
		root.add_child(cell)
		labels.append(label)
		styles.append(cell_style)
	return {"root": root, "labels": labels, "styles": styles, "cache": []}


func _set_scoreboard_row(
	row: Dictionary,
	values: Array,
	header: bool,
	is_player: bool,
	is_ally: bool
) -> void:
	var labels: Array = row["labels"]
	var styles: Array = row["styles"]
	var text_color := Color(0.86, 0.94, 0.80)
	var background := Color(0.08, 0.095, 0.045, 0.96)
	if header:
		text_color = Color(0.03, 0.20, 0.02)
		background = Color(0.34, 0.94, 0.18, 0.98)
	elif is_player:
		text_color = Color(0.98, 1.0, 0.96)
		background = Color(0.12, 0.58, 0.055, 0.98)
	elif is_ally:
		background = Color(0.03, 0.14, 0.025, 0.96)
	for column in mini(values.size(), labels.size()):
		var label := labels[column] as Label
		var value := str(values[column])
		if label.text != value:
			label.text = value
		label.add_theme_color_override("font_color", text_color)
		(styles[column] as StyleBoxFlat).bg_color = background


func _update_mode_label() -> void:
	if _mode_label == null:
		return
	var score_line := ""
	if mode_index == 1:
		score_line = "  •  PLAYER %d — %d BOT LEADER" % [player_score, enemy_score]
	elif mode_index == 2 and is_instance_valid(_convoy):
		var completed_time := 0.0
		for phase_index in mini(_convoy_phase, 3):
			completed_time += float(CONVOY_PHASE_DURATIONS[phase_index])
		var total_time := 0.0
		for phase_duration: float in CONVOY_PHASE_DURATIONS:
			total_time += phase_duration
		var time_progress := clampf(
			(completed_time + _generator_phase_elapsed) / total_time, 0.0, 1.0
		)
		score_line = "  •  MISSION %d%%  •  STAGE %d/4" % [
			roundi(time_progress * 100.0),
			mini(_convoy_phase + 1, 4),
		]
	elif mode_index == 3:
		score_line = "  •  SIGNAL %d/3  •  PATROLS %d/%d" % [
			_offline_fragments_collected,
			_offline_kills,
			_offline_required_kills,
		]
	elif mode_index in [4, 5] and is_instance_valid(_objective_mode):
		score_line = "  •  " + _objective_mode.get_score_line()
	_mode_label.text = "G: BATTLE MENU  •  %s%s  •  ◆ %d\n%s" % [
		MODE_NAMES[mode_index], score_line, _player.currency, mission_message,
	]
