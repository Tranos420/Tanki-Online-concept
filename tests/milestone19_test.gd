extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 19 arena loads.")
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

	var shader_source := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		shader_source.contains("depth_prepass_alpha")
		and shader_source.contains("ALPHA = 1.0 - max(death_fade_amount, spawn_ghost_amount)")
		and shader_source.contains("wreck_surface = wreck_detail"),
		"Death uses real shader alpha and a visible destroyed atlas instead of green/black paint."
	)
	player.apply_damage(999999.0, target)
	player.apply_death_blast(Vector3.RIGHT, 6200.0)
	var suspension := player.get_node("SuspensionRig") as TankSuspensionVisual
	visuals.set_death_fade(0.60)
	_check(
		not player.is_alive
		and player.freeze
		and suspension._wreck_mode
		and suspension._wreck_offset_velocity.length() > 0.5
		and is_equal_approx(
			float(visuals._tank_materials[0].get_shader_parameter("death_fade_amount")),
			0.60
		),
		"A solid wreck receives a damped visual blast and its hull/turret fade together."
	)

	var twins2 := load("res://config/weapons/twins_m2.tres") as WeaponProfile
	var fire0 := load("res://config/weapons/firebird_m0.tres") as WeaponProfile
	var fire2 := load("res://config/weapons/firebird_m2.tres") as WeaponProfile
	var wasp0 := load("res://config/tanks/wasp_light.tres") as TankHandlingProfile
	var weapon_source := FileAccess.get_file_as_string("res://scripts/weapons/hitscan_weapon.gd")
	_check(
		twins2.muzzle_lateral_correction_m <= -0.60
		and fire0.damage >= 9.0
		and fire2.damage >= 13.5
		and wasp0.moving_turn_speed_degrees <= 114.0
		and weapon_source.contains("_fire_firebird_cone")
		and weapon_source.contains("base_direction.slerp(offset.normalized(), 0.78)"),
		"Twins M2, Firebird multi-target, Wasp cornering and medium auto-aim are rebalanced."
	)
	var rail_source := FileAccess.get_file_as_string("res://scripts/effects/railgun_charge_effect.gd")
	_check(
		rail_source.contains("core.height = 3.10")
		and rail_source.contains("for depth in [0.34, 1.48, 2.58]"),
		"Railgun charge illuminates the middle and rear barrel, not only the muzzle tip."
	)

	var supply_hud := arena.get_node("HUD/SupplyStatus") as SupplyStatusHud
	supply_hud._process(1.0)
	var no_icons := true
	for slot: Control in supply_hud._slots.values():
		no_icons = no_icons and slot.get_node_or_null("Icon") == null
	_check(not supply_hud.visible and no_icons, "Supply HUD is hidden when empty and uses clean text chips without logos.")
	player.reset_combat_state()
	player.activate_powerup("double_damage", 20.0)
	supply_hud._process(1.0)
	_check(
		supply_hud.visible
		and (supply_hud._slots["double_damage"] as Control).visible
		and not (supply_hud._slots["double_armor"] as Control).visible,
		"Only active supplies and their timers appear."
	)

	modes.select_mode(3)
	await _wait(35)
	var batched_forest := 0
	var castle_parts := 0
	var castle_ramps := 0
	for child: Node in courses._course_root.get_children():
		if child is MultiMeshInstance3D:
			batched_forest += 1
		if child.name.begins_with("Castle"):
			castle_parts += 1
		if child.name.begins_with("CastleRamp"):
			castle_ramps += 1
	_check(
		batched_forest >= 6 and castle_parts >= 16 and castle_ramps == 2,
		"Green Sector batches the forest and adds a gated castle with two broad ramps."
	)
	modes._advance_offline_stage(0)
	_check(
		is_instance_valid(modes._offline_companion)
		and modes._offline_companion.team_id == 1,
		"The first recovered signal introduces a friendly escort companion."
	)
	modes._advance_offline_stage(2)
	var boss_supplies := modes._juggernaut.get_active_powerups()
	_check(
		is_instance_valid(modes._juggernaut)
		and boss_supplies.has("double_damage")
		and boss_supplies.has("double_armor")
		and boss_supplies.has("speed_boost")
		and boss_supplies.has("repair_kit"),
		"The Castle Warden starts with every supply active."
	)

	var voice := modes._load_pcm_voice(
		"res://assets/local_generated/audio/voice/castle_warden.wav"
	)
	_check(
		voice != null and voice.get_length() > 3.0,
		"Raw PCM voice-over is decoded from the embedded PCK path."
	)
	var ai_source := FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd")
	var stream_source := FileAccess.get_file_as_string("res://scripts/effects/firebird_stream.gd")
	_check(
		ai_source.contains("tank.damaged.connect(_on_tank_damaged)")
		and ai_source.contains("_get_patrol_goal")
		and ai_source.contains("_navigation_refresh_remaining")
		and stream_source.contains("func prepare_pool()"),
		"Bots react/patrol and expensive AI/fire particles are throttled or pooled."
	)

	arena.queue_free()
	await process_frame
	await process_frame
	_finish()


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
		print("MILESTONE 19 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		push_error("MILESTONE 19 FAILED: %s" % ", ".join(_failures))
		quit(1)
