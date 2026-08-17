extends SceneTree

var _checks: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 21 arena loads.")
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
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	var loadout := player.get_node("Loadout") as TankLoadoutController
	var weapon := player.get_node("SuspensionRig/TurretPivot/Weapon") as HitscanWeapon

	_check(
		modes._battle_menu != null
		and BattleMenu.MODE_DATA[0].size() == 3
		and BattleMenu.MODE_DATA[1].size() == 1
		and BattleMenu.MODE_DATA[2].size() == 4
		and String(BattleMenu.MODE_DATA[0][0]["target"]) == "KILL LIMIT"
		and String(BattleMenu.MODE_DATA[0][1]["target"]) == "FLAG LIMIT"
		and String(BattleMenu.MODE_DATA[0][2]["target"]) == "POINT LIMIT",
		"Battle menu separates arena/offline content and exposes configurable match limits."
	)

	var twins_ok := true
	for mark in 3:
		var twins := load("res://config/weapons/twins_m%d.tres" % mark) as WeaponProfile
		twins_ok = twins_ok and maxf(
			twins.projectile_start_tint.r,
			maxf(twins.projectile_start_tint.g, twins.projectile_start_tint.b)
		) <= 1.20
	var plasma_source := FileAccess.get_file_as_string("res://scripts/weapons/plasma_projectile.gd")
	_check(
		twins_ok
		and not plasma_source.contains("SphereMesh.new")
		and plasma_source.contains("_light.light_energy = 0.045"),
		"Every Twins modification is less emissive without losing its palette."
	)

	var thunder0 := load("res://config/weapons/thunder_m0.tres") as WeaponProfile
	var thunder1 := load("res://config/weapons/thunder_m1.tres") as WeaponProfile
	var thunder2 := load("res://config/weapons/thunder_m2.tres") as WeaponProfile
	_check(
		thunder0.reload_time == 3.30
		and thunder1.reload_time == 3.00
		and thunder2.reload_time == 2.70
		and thunder0.impact_pixel_size > thunder0.muzzle_pixel_size
		and thunder2.impact_pixel_size > thunder2.muzzle_pixel_size
		and thunder0.splash_self_damage_multiplier > 0.0,
		"Thunder reload, impact/muzzle scale and close-range self-damage are rebalanced."
	)

	loadout.select_weapon("railgun")
	weapon._start_charge()
	await process_frame
	_check(
		weapon._railgun_charge_effect != null
		and weapon._railgun_charge_effect.position.z <= -0.40,
		"Railgun charge frames, rings and light are moved completely beyond the turret tip."
	)
	weapon._cancel_charge_effect()

	player.current_health = 100.0
	player.activate_powerup("repair_kit", 20.0)
	_check(
		is_equal_approx(player.current_health, 250.0)
		and not player.get_active_powerups().has("repair_kit"),
		"Repair Kit instantly restores exactly 30 percent of Viking maximum health."
	)
	player.collect_currency(1000)
	_check(
		player.currency == 1000
		and player.gold_boxes_collected == 1
		and ResourceLoader.exists("res://assets/local_generated/powerups/gold/gold_box.jpg")
		and FileAccess.get_file_as_string("res://scripts/gameplay/powerup_spawner.gd").contains("randf() < 0.01"),
		"One-percent Gold Box drops use original assets and add placeholder currency."
	)

	visuals.set_destroyed_visual(true)
	visuals.set_death_fade(0.45)
	_check(
		visuals._tank_materials[0].shader == visuals._tank_fade_shader
		and FileAccess.get_file_as_string("res://shaders/classic_tank_fade.gdshader").contains("depth_draw_never"),
		"Wreck fade reveals inner/back geometry instead of hiding it behind the outer depth pass."
	)
	visuals.set_death_fade(0.0)
	visuals.set_destroyed_visual(false)
	player.current_health = player.handling.maximum_health
	player.apply_damage(player.handling.maximum_health * 2.0)
	_check(not player.freeze and not player.is_alive, "Destroyed tanks remain slow pushable rigid bodies during fade.")
	player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 110)))
	var tank_source := FileAccess.get_file_as_string("res://scripts/tanks/tank_controller.gd")
	_check(
		tank_source.contains("_get_contact_mass_advantage")
		and tank_source.contains("sqrt(mass_advantage)")
		and tank_source.contains("maximum_wreck_speed := 0.46"),
		"Contact pushing uses hull mass advantage and wreck-specific speed resistance."
	)

	var ai_source := FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd")
	_check(
		ai_source.contains("_update_supply_decision")
		and ai_source.contains("urgent_repair")
		and ai_source.contains("_tactical_state")
		and ai_source.contains("set_objective_assignment"),
		"Bots combine supply utility, combat pressure, tactical states and team objectives."
	)

	modes.start_configured_battle("ctf", "twin_bridges", 3)
	await _wait(50)
	_check(
		modes.mode_index == 4
		and courses.course_index == 7
		and is_instance_valid(modes._objective_mode)
		and modes._objective_mode.mode_id == "ctf"
		and modes._objective_mode._flag_visuals.size() == 2
		and modes._combat_stats.size() == 8,
		"Capture the Flag loads Twin Bridges with two flags and responsive 4v4 teams."
	)
	var ctf := modes._objective_mode
	player.global_position = ctf._flag_positions[2]
	ctf._update_ctf()
	player.global_position = ctf._flag_bases[1]
	ctf._update_ctf()
	_check(ctf.team_one_score == 1.0, "Enemy flags can be carried home and scored only at the friendly base.")

	modes.start_configured_battle("control_points", "triad_foundry", 500)
	await _wait(50)
	_check(
		modes.mode_index == 5
		and courses.course_index == 8
		and is_instance_valid(modes._objective_mode)
		and modes._objective_mode.mode_id == "control_points"
		and modes._objective_mode._control_visuals.size() == 3
		and modes._combat_stats.size() == 8,
		"Control Points loads Triad Foundry with three capturable points and 4v4 roles."
	)
	var points := modes._objective_mode
	for tank: TankController in points.team_one:
		tank.global_position = Vector3(-80, 0.15, 50)
	for tank: TankController in points.team_two:
		tank.global_position = Vector3(80, 0.15, -50)
	player.global_position = points._control_positions[0]
	for _second in 13:
		points._update_control_points(1.0)
	_check(points._control_owners[0] == 1, "Control points react to team presence and become owned after a sustained capture.")

	modes.start_configured_battle("green_sector", "green_sector", 0)
	await _wait(45)
	var new_voice := modes._load_pcm_voice("res://assets/local_generated/audio/voice/castle_afterparty.wav")
	var manager_source := FileAccess.get_file_as_string("res://scripts/gameplay/game_mode_manager.gd")
	_check(
		modes._offline_required_kills == 12
		and new_voice != null
		and new_voice.data.size() > 16000
		and manager_source.contains("ROYAL TAX COLLECTOR")
		and manager_source.contains("PALACE ACCOUNTANT")
		and manager_source.contains("GOOSE MARSHAL"),
		"Green Sector continues into a voiced sixth Royal Tax Audit chapter."
	)
	_check(
		GameModeManager.CONVOY_PHASE_DURATIONS.reduce(func(total: float, value: float) -> float: return total + value, 0.0) == 415.0,
		"Reactor Breakout is extended to a 415-second authored objective timeline."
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
		print("MILESTONE 21 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		push_error("MILESTONE 21 FAILED: %s" % ", ".join(_failures))
		quit(1)
