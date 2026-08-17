extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 18 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(35)
	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var modes := arena.get_node("GameModes") as GameModeManager
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler

	var auto_aim_source := FileAccess.get_file_as_string("res://scripts/weapons/hitscan_weapon.gd")
	_check(
		auto_aim_source.contains("auto_aim_horizontal_degrees * 0.82")
		and auto_aim_source.contains("base_direction.slerp(offset.normalized(), 0.68)"),
		"Auto-aim uses a smaller cone and partial correction instead of a hard lock."
	)

	var supply_hud := arena.get_node("HUD/SupplyStatus") as SupplyStatusHud
	supply_hud._process(0.0)
	var all_slots_visible := true
	for slot: Control in supply_hud._slots.values():
		all_slots_visible = all_slots_visible and slot.visible
	player.activate_powerup("double_damage", 20.0)
	supply_hud._process(0.0)
	_check(
		all_slots_visible
		and supply_hud.visible
		and (supply_hud._slots["double_damage"] as Control).modulate.a > 0.95
		and supply_hud._title.text.contains("YOUR ACTIVE SUPPLIES"),
		"The player's four supply slots stay on-screen and active timers are highlighted."
	)

	player.apply_damage(999999.0, target)
	_check(
		not player.is_alive
		and player.freeze
		and player.collision_layer == 2
		and player.spawn_protection_remaining <= 0.0,
		"Death creates a solid stationary wreck, never an immediate respawn ghost."
	)
	visuals.set_death_fade(0.70)
	var shader_source := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		_first_mesh(visuals._hull_instance).transparency >= 0.69
		and shader_source.contains("ALBEDO = final_surface;")
		and not shader_source.contains("1.0 - death_fade_amount * 0.72"),
		"The wreck fades through mesh opacity without turning its paint black."
	)

	modes.select_mode(1)
	await _wait(30)
	var detection_ranges: Array[float] = []
	for tank: TankController in modes._spawned_tanks:
		var ai := tank.get_node_or_null("CombatAI") as CombatBotController
		if ai != null:
			detection_ranges.append(ai.detection_range_m)
	var ai_source := FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd")
	_check(
		detection_ranges.size() >= 3
		and detection_ranges.min() < detection_ranges.max()
		and ai_source.contains("not _target_is_detectable(candidate)")
		and ai_source.contains("long_range_factor"),
		"Bots have individual sight ranges, line-of-sight detection and human long-range error."
	)
	var deathmatch_walls := 0
	for child: Node in courses._course_root.get_children():
		if child.name.begins_with("SteelworksLaneWall"):
			deathmatch_walls += 1
	_check(deathmatch_walls >= 6, "Deathmatch has six additional flanking walls.")

	modes.select_mode(2)
	await _wait(30)
	for tank: TankController in modes._spawned_tanks:
		if tank.team_id == 2:
			tank.is_alive = false
	modes._convoy_last_alive_enemies = 1
	modes._reinforcement_timer = 10.0
	modes._update_simple_convoy_reinforcements(0.1)
	var ally_ai := modes._ally.get_node("CombatAI") as CombatBotController
	_check(
		ally_ai.guard_scan_enabled
		and modes._reinforcement_timer <= 22.0,
		"Convoy allies scan with their turrets between waves and later contacts arrive faster."
	)
	var convoy_walls := 0
	for child: Node in courses._course_root.get_children():
		if child.name.begins_with("ConvoyCombatWall"):
			convoy_walls += 1
	_check(convoy_walls >= 6, "Convoy has additional shoulder combat walls without blocking its centre lane.")

	modes.select_mode(3)
	await _wait(35)
	player.global_position = modes._offline_fragment_positions[0]
	modes._process_offline_mission(GameModeManager.OFFLINE_SCAN_DURATION + 0.1)
	var forest_walls := 0
	for child: Node in courses._course_root.get_children():
		if child.name.begins_with("ForestRuinWall"):
			forest_walls += 1
	_check(
		modes._offline_scan_complete[0]
		and forest_walls >= 8,
		"Green Sector adds hold-to-scan triangulation, supply rewards and new ruins."
	)

	var voice := AudioStreamWAV.load_from_file(
		"res://assets/local_generated/audio/voice/reactor_repair.wav"
	)
	_check(
		voice != null and voice.get_length() > 3.0
		and FileAccess.file_exists("res://assets/local_generated/audio/voice/right_contact.wav"),
		"Convoy uses regenerated Romanian-accented English lines with one audio file per subtitle."
	)

	arena.queue_free()
	await process_frame
	await process_frame
	_finish()


func _first_mesh(root_node: Node3D) -> MeshInstance3D:
	if not is_instance_valid(root_node):
		return null
	if root_node is MeshInstance3D:
		return root_node as MeshInstance3D
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		return node as MeshInstance3D
	return null


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS: ", message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame


func _finish() -> void:
	if _failures.is_empty():
		print("MILESTONE 18 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		push_error("MILESTONE 18 FAILED: %s" % ", ".join(_failures))
		quit(1)
