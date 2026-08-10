extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 13 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(35)

	var player := arena.get_node("Player") as TankController
	var modes := arena.get_node("GameModes") as GameModeManager
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	var weapons := player.get_node("Loadout") as TankLoadoutController
	var graphics_panel := arena.get_node("HUD/GraphicsSettingsPanel")
	var graphics_settings := root.get_node_or_null("GraphicsSettings")

	var wasp := load("res://config/tanks/wasp_light.tres") as TankHandlingProfile
	var viking := load("res://config/tanks/classic_tanki.tres") as TankHandlingProfile
	var mammoth := load("res://config/tanks/mammoth_heavy.tres") as TankHandlingProfile
	_check(
		wasp.reverse_acceleration > wasp.acceleration
		and viking.reverse_acceleration > viking.acceleration
		and mammoth.reverse_acceleration > 2.8,
		"Reverse acceleration is materially stronger on all three hull classes."
	)
	_check(
		wasp.acceleration <= 5.8 and viking.acceleration <= 4.8,
		"Wasp and Viking forward acceleration no longer feels permanently speed-boosted."
	)
	_check(
		wasp.moving_turn_speed_degrees > viking.moving_turn_speed_degrees
		and viking.moving_turn_speed_degrees > mammoth.moving_turn_speed_degrees,
		"Moving turn tune keeps Wasp tightest, Viking medium and Mammoth widest."
	)

	player.current_health = player.handling.maximum_health * 0.42
	hulls.select_hull("mammoth")
	_check(
		is_equal_approx(
			player.current_health / player.handling.maximum_health,
			0.42
		),
		"Changing hull updates maximum HP while preserving the current health percentage."
	)
	hulls.select_hull("viking")
	player.reset_combat_state(player.global_transform)

	_check(
		graphics_settings != null
		and graphics_settings.get_settings().has(&"light_from_tank")
		and graphics_panel.get_node_or_null("Columns/Left/LightFromTank") != null,
		"Light from the tank is an independent graphics option."
	)
	var muzzle := player.get_node("SuspensionRig/TurretPivot/MuzzlePoint/MuzzleFlash") as MuzzleFlash
	_check(
		muzzle._shot_light != null and muzzle._shot_light.omni_range <= 6.3,
		"Weapon lighting is reduced instead of washing out the whole tank."
	)

	weapons.select_weapon("firebird")
	var firebird := player.weapon.profile
	_check(
		firebird.magazine_capacity >= 48
		and firebird.damage <= 5.3
		and firebird.burning_damage_per_second <= 7.3,
		"Firebird has a larger magazine and lower direct/burning DPS."
	)
	var stream := player.weapon._firebird_stream
	stream.emitting = true
	stream._process(0.2)
	_check(
		stream._flame_light != null
		and stream._flame_light.light_color.r > stream._flame_light.light_color.g
		and not muzzle._continuous_glow,
		"Firebird lights the emitted flame volume and never leaves a white muzzle ribbon."
	)
	stream.emitting = false
	player.weapon._set_continuous_fire_active(false)
	var firebird_source := FileAccess.get_file_as_string("res://scripts/effects/firebird_stream.gd")
	_check(
		firebird_source.contains("end_scale\": randf_range(0.86, 1.06)")
		and firebird.flame_pixel_size <= 0.0181,
		"Firebird atlas particles use the slightly larger M14 flame envelope."
	)
	var tank_shader := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		tank_shader.contains("burn_amount * 0.20")
		and tank_shader.contains("vec3(0.15, 0.018, 0.012)"),
		"Burn paint is a gradual 20 percent dark-red overlay, not instant bright red."
	)

	weapons.select_weapon("railgun")
	_check(
		player.weapon.profile.body_recoil_multiplier >= 0.24
		and player.weapon.profile.beam_spread_multiplier <= 1.60,
		"Railgun moves the hull more while keeping its textured fade controlled."
	)
	var rail_source := FileAccess.get_file_as_string("res://scripts/effects/railgun_beam.gd")
	_check(
		rail_source.contains("emission_energy_multiplier = 1.05")
		and rail_source.contains("pixel_size * 1.18"),
		"Railgun filaments use a softer, thinner textured glow."
	)

	var dust := player.get_node("TrackDust") as TankTrackDust
	var dust_source := FileAccess.get_file_as_string("res://scripts/effects/tank_track_dust.gd")
	_check(
		dust._texture is GradientTexture2D
		and dust_source.contains("var lateral :=")
		and dust_source.contains("along_track"),
		"Soft radial dust spawns under both track contact strips, not from the tank center."
	)

	var shots_before := player.weapon.shots_fired
	player.is_alive = false
	player.weapon.fire(false)
	_check(player.weapon.shots_fired == shots_before, "A dead player cannot fire.")
	var controller_source := FileAccess.get_file_as_string("res://scripts/tanks/tank_controller.gd")
	_check(
		controller_source.contains("if player_control and is_alive"),
		"A dead player no longer reads movement input."
	)
	player.reset_combat_state(player.global_transform)
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	visuals.set_destroyed_visual(true)
	visuals.set_death_fade(0.5)
	_check(
		is_equal_approx(
			float(visuals._tank_materials[0].get_shader_parameter("death_fade_amount")),
			0.5
		),
		"Destroyed tanks fade through their material instead of vanishing instantly."
	)
	var death_source := FileAccess.get_file_as_string("res://scripts/effects/tank_death_explosion.gd")
	_check(
		death_source.contains("_elapsed >= 2.35"),
		"The death effect outlives the full 2.12 second explosion sound tail."
	)
	player.reset_combat_state(player.global_transform)

	modes.select_mode(1)
	await _wait(25)
	var has_old_ramp := false
	for child: Node in courses._course_root.get_children():
		if child.name.contains("Ramp"):
			has_old_ramp = true
	_check(
		courses._course_root.get_node_or_null("SteelworksGround") != null
		and courses._course_root.get_node_or_null("CentralCoverNorth") != null
		and not has_old_ramp,
		"Deathmatch uses the rebuilt flat Steelworks arena without inaccessible ramps."
	)

	courses.select_course(5)
	_check(
		courses._course_root.get_node_or_null("TableRampUp") != null
		and courses._course_root.get_node_or_null("ParkourBridge") != null
		and TestCourseManager.TEST_COURSE_ORDER.has(5),
		"The new Parkour Ridge map is included in the M-key test-map rotation."
	)

	modes.select_mode(2)
	await _wait(35)
	_check(
		is_instance_valid(modes._ally)
		and is_instance_valid(modes._engineer)
		and modes._ally_order_label != null,
		"Convoy starts with two visible allies and a persistent J-order indicator."
	)
	modes._convoy.global_position.z = 45.0
	modes._process_convoy_breakout(0.1)
	var ally_ai := modes._ally.get_node("CombatAI") as CombatBotController
	var engineer_ai := modes._engineer.get_node("CombatAI") as CombatBotController
	_check(
		modes._convoy_phase == 1
		and ally_ai.role == "convoy"
		and engineer_ai.role == "convoy"
		and not ally_ai.waypoints.is_empty()
		and not engineer_ai.waypoints.is_empty()
		and ally_ai.waypoints[0] != engineer_ai.waypoints[0],
		"The two allied tanks automatically take separate generator objectives."
	)
	modes._ally.global_position = modes._generator_positions[0]
	modes._engineer.global_position = modes._generator_positions[1]
	modes._update_generator_capture(4.1)
	_check(modes._convoy_phase == 2, "Both generator objectives complete without leaving the player alone.")
	modes._update_route_choice(8.1)
	_check(
		modes._convoy_phase == 3 and modes._route_choice == "safe",
		"Convoy automatically resumes on the safe route if the player does not choose."
	)
	var order_before := modes._ally_order_index
	modes._cycle_ally_order()
	_check(
		modes._ally_order_index != order_before
		and modes._ally_order_label.text.contains("J: ALLY ORDER"),
		"J cycles Follow, Defend and Attack and the active order stays visible."
	)
	_check(
		InputMap.has_action(&"show_scoreboard")
		and modes._scoreboard_panel != null
		and modes._scoreboard_grid != null
		and modes._combat_stats.size() >= 6,
		"Holding Tab has a live player/bot scoreboard with combatants registered."
	)

	for node: Node in arena.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node: Node in arena.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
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
		print("MILESTONE 13 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 13 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
