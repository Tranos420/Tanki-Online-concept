extends SceneTree

var _checks: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 23 arena loads.")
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

	_check(
		modes.MODE_NAMES.size() == 6
		and courses.COURSE_NAMES.size() == 9
		and BattleMenu.MODE_DATA[2].size() == 2,
		"Green Sector II and Operation Blackout are removed from every playable menu."
	)

	var twins0 := load("res://config/weapons/twins_m0.tres") as WeaponProfile
	var twins1 := load("res://config/weapons/twins_m1.tres") as WeaponProfile
	var twins2 := load("res://config/weapons/twins_m2.tres") as WeaponProfile
	_check(
		twins0.damage == 20.0 and twins1.damage == 22.0 and twins2.damage == 24.0
		and twins2.damage / twins0.damage <= 1.21,
		"M0 is useful and M1/M2 progression is compressed rather than dominant."
	)
	var viking0 := load("res://config/tanks/classic_tanki.tres") as TankHandlingProfile
	var viking1 := load("res://config/tanks/classic_tanki_m1.tres") as TankHandlingProfile
	var wasp0 := load("res://config/tanks/wasp_light.tres") as TankHandlingProfile
	var mammoth0 := load("res://config/tanks/mammoth_heavy.tres") as TankHandlingProfile
	_check(
		viking0.maximum_speed == 10.9 and viking0.maximum_speed < viking1.maximum_speed
		and wasp0.maximum_speed == 13.2 and mammoth0.maximum_speed == 5.45,
		"Every M0 hull is noticeably slower while M1/M2 remain ordered upgrades."
	)
	_check(
		twins0.projectile_start_tint == Color.WHITE
		and twins0.projectile_end_tint == twins1.projectile_start_tint
		and twins1.projectile_end_tint == twins2.projectile_start_tint
		and twins2.projectile_launch_texture_path.contains("twins_m1/charge.png")
		and twins2.projectile_launch_duration >= 0.30
		and twins2.projectile_start_tint.a == 1.0
		and twins2.projectile_end_tint.a == 1.0
		and twins2.projectile_start_tint.b > twins2.projectile_start_tint.g
		and twins2.projectile_end_tint.r > twins2.projectile_end_tint.b,
		"Twins colors progress white→blue, blue→purple and smoothly purple→yellow."
	)
	var plasma_source := FileAccess.get_file_as_string("res://scripts/weapons/plasma_projectile.gd")
	_check(
		plasma_source.contains("smoothstep")
		and plasma_source.contains("sqrt(1.0 - blend)")
		and not plasma_source.contains("SphereMesh.new"),
		"Twins bullets use a high-coverage smooth cross-fade without a white core."
	)

	var smoky0 := load("res://config/weapons/smoky_m0.tres") as WeaponProfile
	var smoky2 := load("res://config/weapons/smoky_m2.tres") as WeaponProfile
	var firebird0 := load("res://config/weapons/firebird_m0.tres") as WeaponProfile
	var firebird2 := load("res://config/weapons/firebird_m2.tres") as WeaponProfile
	var thunder0 := load("res://config/weapons/thunder_m0.tres") as WeaponProfile
	var thunder2 := load("res://config/weapons/thunder_m2.tres") as WeaponProfile
	var rail0 := load("res://config/weapons/railgun_m0.tres") as WeaponProfile
	var rail2 := load("res://config/weapons/railgun_m2.tres") as WeaponProfile
	_check(
		smoky0.reload_time <= 1.68 and smoky2.reload_time <= 1.48
		and firebird0.damage <= 14.0 and firebird2.damage <= 17.0
		and firebird2.burning_damage_per_second <= 17.0,
		"Smoky reloads faster and Firebird direct/burning damage is reduced."
	)
	_check(
		rail0.turret_rotation_speed_degrees == 32.0
		and rail2.turret_rotation_speed_degrees == 36.0
		and thunder0.turret_rotation_speed_degrees == 44.0
		and thunder2.turret_rotation_speed_degrees == 48.0,
		"Railgun rotates slower while Thunder rotates slightly faster."
	)
	_check(
		twins0.impact_impulse >= 1350.0 and smoky0.impact_impulse >= 3500.0
		and thunder0.impact_impulse >= 5000.0 and rail0.impact_impulse >= 9000.0,
		"Shots apply the stronger M23 target-physics impact."
	)

	var playable_bounds := {
		"steelworks": Vector2(82, 82), "parkour": Vector2(34, 158),
		"reactor_canyon": Vector2(47, 163), "green_sector": Vector2(148, 148),
		"twin_bridges": Vector2(88, 108), "triad_foundry": Vector2(108, 78),
	}
	for map_id: String in playable_bounds:
		var points := courses.get_spawn_points(map_id, 0)
		var bounds: Vector2 = playable_bounds[map_id]
		var unique := {}
		var inside := not points.is_empty()
		for point: Vector3 in points:
			inside = inside and absf(point.x) <= bounds.x and absf(point.z) <= bounds.y and point.y >= 0.0
			unique["%.2f/%.2f" % [point.x, point.z]] = true
		_check(inside and unique.size() == points.size(), "%s has unique grounded spawn pockets." % map_id)

	for course_id in [0, 1, 2, 3, 4, 5, 6, 7, 8]:
		courses.select_course(course_id)
		await _wait(2)
		var props := courses._course_root.find_children("*", "RigidBody3D", true, false)
		_check(not props.is_empty(), "Playable course %d contains pushable/destructible interaction props." % course_id)
	courses.select_course(7)
	await _wait(2)
	_check(
		courses.get_node_or_null("Course_7/FlagBridgeFlat") != null
		and courses._course_root.find_children("*Ramp*", "StaticBody3D", true, false).is_empty()
		and courses._course_root.find_children("*FlagBase*", "StaticBody3D", true, false).is_empty(),
		"CTF uses flat bridges and the flag bases contain no blocking collider."
	)

	modes.start_configured_battle("deathmatch", "steelworks", 12)
	await _wait(12)
	_check(modes._combat_stats.size() == 10, "Deathmatch runs a ten-tank free-for-all on the larger map.")
	var first_roster: Array[String] = modes._current_enemy_names.duplicate()
	modes.start_configured_battle("deathmatch", "steelworks", 12)
	await _wait(12)
	var second_roster: Array[String] = modes._current_enemy_names.duplicate()
	var repeated_enemy := false
	for enemy_name: String in second_roster:
		if enemy_name in first_roster:
			repeated_enemy = true
	_check(not repeated_enemy, "Consecutive matches select a different enemy roster.")

	modes.start_configured_battle("ctf", "twin_bridges", 3)
	await _wait(12)
	_check(
		modes._combat_stats.size() == 12
		and modes._objective_mode._flag_stands.size() == 2
		and modes._objective_mode._flag_stands[1].find_children("*", "CollisionObject3D", true, false).is_empty()
		and modes._objective_mode._flag_stands[2].find_children("*", "CollisionObject3D", true, false).is_empty(),
		"Capture the Flag is 6v6 and both flag stands are collision-free."
	)
	var ctf_rules := modes._objective_mode
	ctf_rules._flag_carriers[2] = player
	ctf_rules._flag_at_base[2] = false
	var drop_event := InputEventAction.new()
	drop_event.action = &"drop_flag"
	drop_event.pressed = true
	ctf_rules._unhandled_input(drop_event)
	_check(
		ctf_rules._flag_carriers[2] == null
		and float(ctf_rules._flag_drop_lock_remaining[2]) > 0.0,
		"F manually drops the carried enemy flag with a pickup lock."
	)
	ctf_rules._flag_carriers[2] = player
	ctf_rules._flag_at_base[2] = false
	ctf_rules._flag_carriers[1] = ctf_rules.team_two[1]
	ctf_rules._flag_at_base[1] = false
	ctf_rules._update_assignments()
	var blue_roles := {"return": 0, "escort_carrier": 0, "attack": 0}
	for blue_tank: TankController in ctf_rules.team_one:
		var blue_ai := blue_tank.get_node_or_null("CombatAI") as CombatBotController
		if blue_ai != null and blue_roles.has(blue_ai.objective_assignment):
			blue_roles[blue_ai.objective_assignment] += 1
	_check(
		blue_roles["return"] == 1
		and blue_roles["escort_carrier"] >= 1
		and blue_roles["attack"] >= 1,
		"CTF keeps one returner, a limited escort and active enemy-base attackers."
	)

	modes.start_configured_battle("control_points", "triad_foundry", 500)
	await _wait(12)
	var control_root := modes._objective_mode._control_visuals[0]
	_check(
		modes._combat_stats.size() == 12
		and modes._objective_mode._control_visuals.size() == 3
		and control_root.get_node_or_null("CaptureRing3D") != null
		and control_root.get_node_or_null("CaptureBeacon3D") != null
		and control_root.get_node_or_null("OriginalControlPointModel") == null,
		"Control Points is 6v6 with clean procedural 3D rings and beacons."
	)

	modes.start_configured_battle("green_sector", "green_sector", 0)
	await _wait(12)
	_check(
		is_instance_valid(modes._offline_companion)
		and courses._course_root.find_children("*Antenna*", "Node3D", true, false).size() > 0,
		"Green Sector starts with an ally and coherent procedural landmarks."
	)
	modes._advance_offline_stage(0)
	await _wait(5)
	_check(is_instance_valid(modes._offline_support_ally), "Green Sector adds a second balanced ally after the first sector.")

	player.spawn_protection_remaining = 0.0
	player.current_health = player.handling.maximum_health * 0.25
	player.activate_powerup("repair_kit")
	var after_instant := player.current_health
	player._update_powerups(3.5)
	var after_gradual := player.current_health
	player.apply_damage(10.0)
	var after_interrupt := player.current_health
	player._update_powerups(1.0)
	_check(
		is_equal_approx(after_instant, player.handling.maximum_health * 0.55)
		and after_gradual > after_instant and after_gradual < player.handling.maximum_health
		and not player._powerup_timers.has("repair_kit")
		and is_equal_approx(player.current_health, after_interrupt),
		"Repair Kit heals 30% instantly, continues toward full, and damage cancels the gradual heal."
	)
	var paint_loadout := player.get_node_or_null("PaintLoadout") as PaintLoadoutController
	paint_loadout.select_paint_by_id("amethyst")
	_check(
		paint_loadout.current_profile.get_protection("railgun") == 0.08
		and paint_loadout.current_profile.turret_protections.size() == 3
		and player.paint_profile == paint_loadout.current_profile,
		"Paints are selectable and expose editable five-to-fifteen-percent turret protections."
	)

	var ai_source := FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd")
	_check(
		ai_source.contains("personality")
		and ai_source.contains("_find_railgun_exit_prediction")
		and ai_source.contains("_is_thunder_weapon")
		and ai_source.contains("_is_twins_weapon"),
		"Bots use personalities plus weapon-specific Railgun, Thunder, Twins and Firebird movement."
	)

	arena.queue_free()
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
		print("MILESTONE 23 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		push_error("MILESTONE 23 FAILED: %s" % ", ".join(_failures))
		quit(1)
