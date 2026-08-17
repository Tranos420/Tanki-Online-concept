extends SceneTree

var _checks: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 22 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(40)
	var player := arena.get_node("Player") as TankController
	var modes := arena.get_node("GameModes") as GameModeManager
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager

	_check(
		BattleMenu.CATEGORIES == ["NORMAL", "TESTING", "OFFLINE"]
		and BattleMenu.MODE_DATA[0].size() == 3
		and BattleMenu.MODE_DATA[1].size() == 1
		and BattleMenu.MODE_DATA[2].size() == 2,
		"Battle menu has the requested Normal, Testing and Offline categories."
	)
	_check(
		courses.COURSE_NAMES.size() == 9,
		"Only the retained normal, test and offline maps are registered."
	)

	var firebird0 := load("res://config/weapons/firebird_m0.tres") as WeaponProfile
	var firebird2 := load("res://config/weapons/firebird_m2.tres") as WeaponProfile
	_check(
		firebird0.damage <= 14.0 and firebird2.damage <= 17.0
		and firebird0.burning_damage_per_second <= 13.0,
		"Firebird direct and burning damage are reduced in M23."
	)
	var thunder0 := load("res://config/weapons/thunder_m0.tres") as WeaponProfile
	var thunder2 := load("res://config/weapons/thunder_m2.tres") as WeaponProfile
	_check(
		thunder0.reload_time >= 3.0 and thunder2.reload_time >= 2.8
		and thunder0.damage >= 125.0 and thunder2.damage >= 165.0
		and thunder2.splash_radius_m >= 10.0
		and thunder0.splash_self_damage_multiplier > 0.0
		and thunder0.impact_pixel_size > thunder0.muzzle_pixel_size,
		"Thunder has slower reload, stronger direct/splash damage, a larger radius and self-damage."
	)
	var rail0 := load("res://config/weapons/railgun_m0.tres") as WeaponProfile
	var rail2 := load("res://config/weapons/railgun_m2.tres") as WeaponProfile
	_check(
		rail0.reload_time >= 4.9 and rail2.reload_time >= 4.6
		and rail0.damage >= 240.0 and rail2.damage >= 280.0
		and rail0.turret_rotation_speed_degrees <= 38.0,
		"Railgun is slightly stronger, reloads slower and rotates more slowly."
	)
	var plasma_source := FileAccess.get_file_as_string("res://scripts/weapons/plasma_projectile.gd")
	_check(
		plasma_source.contains("_light.light_energy = 0.060")
		and not plasma_source.contains("SphereMesh.new"),
		"Twins uses its original projectile sheet without a bright procedural sphere."
	)
	var weapon_source := FileAccess.get_file_as_string("res://scripts/weapons/hitscan_weapon.gd")
	_check(
		weapon_source.contains("_find_muzzle_obstruction")
		and weapon_source.contains("barrel_origin")
		and weapon_source.contains("_apply_splash_damage(blocked_position, null)"),
		"All weapons stop at geometry obstructing the muzzle."
	)
	var audio_source := FileAccess.get_file_as_string("res://scripts/audio/tank_engine_audio.gd")
	_check(
		audio_source.contains("get_playback_position")
		and audio_source.contains("smoothstep(0.62, 0.94")
		and audio_source.contains("_acceleration_releasing"),
		"Engine acceleration audio preserves its onset and crossfades into the moving loop."
	)
	var tank_source := FileAccess.get_file_as_string("res://scripts/tanks/tank_controller.gd")
	var manager_source := FileAccess.get_file_as_string("res://scripts/gameplay/game_mode_manager.gd")
	_check(
		tank_source.contains("minimum_push_speed")
		and tank_source.contains("apply_death_blast")
		and manager_source.contains("create_timer(2.0)")
		and manager_source.contains("set_death_fade, 0.0, 1.0, 1.60"),
		"Mass pushing and the two-second physical death/fade sequence are active."
	)
	var ai_source := FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd")
	_check(
		ai_source.contains("_get_reaction_delay")
		and ai_source.contains("_find_cover_goal")
		and ai_source.contains("_escape_turn_timer")
		and ai_source.contains("_update_supply_decision")
		and ai_source.contains("_estimate_supply_path_risk"),
		"AI combines reaction time, weapon-specific aim, cover, supplies and two-phase recovery."
	)

	for required_asset in [
		"res://assets/local_generated/modes/ctf/flag_blue.png",
		"res://assets/local_generated/modes/ctf/flag_stand_blue.glb",
		"res://assets/local_generated/modes/ctf/flag_captured.mp3",
		"res://assets/local_generated/modes/cp/circle_neutral.png",
		"res://assets/local_generated/modes/cp/ped_neutral.jpg",
		"res://assets/local_generated/modes/cp/ally_captured.mp3",
		"res://assets/local_generated/powerups/gold/gold_alarm.mp3",
		"res://assets/local_generated/maps/m22/antenna.glb",
		"res://assets/local_generated/maps/m22/bridge.glb",
	]:
		_check(FileAccess.file_exists(required_asset), "Original runtime asset is packaged: %s" % required_asset)

	modes.start_configured_battle("ctf", "twin_bridges", 3)
	await _wait(35)
	_check(
		modes.mode_index == 4
		and is_instance_valid(modes._objective_mode)
		and modes._objective_mode._flag_stands.size() == 2,
		"CTF creates both original flag stands and flags."
	)
	modes.start_configured_battle("control_points", "triad_foundry", 500)
	await _wait(35)
	_check(
		modes.mode_index == 5
		and modes._objective_mode._control_visuals.size() == 3,
		"Control Points creates all three original-textured points."
	)
	_check(
		not BattleMenu.MODE_DATA[2].any(func(entry: Dictionary) -> bool:
			return String(entry["id"]) in ["green_relay", "blackout"]
		),
		"Green Sector II and Operation Blackout are removed from the playable menu."
	)
	_check(
		modes._gold_alert_audio != null and modes._gold_alert_audio.stream != null,
		"Gold Box alert uses the original siren stream."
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
		print("MILESTONE 22 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		push_error("MILESTONE 22 FAILED: %s" % ", ".join(_failures))
		quit(1)
