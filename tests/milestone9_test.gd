extends SceneTree

var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 9 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(30)
	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var modes := arena.get_node("GameModes") as GameModeManager
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	var loadout := player.get_node("Loadout") as TankLoadoutController
	var weapon := player.weapon

	for hull_name in ["wasp", "viking", "mammoth"]:
		var variants: Array = hulls.HULLS[hull_name]["variants"]
		_check(
			String(variants[1]).ends_with("_m1")
			and ResourceLoader.exists("res://assets/local_generated/hulls/%s/hull.glb" % variants[1])
			and ResourceLoader.exists("res://assets/local_generated/hulls/%s/details.png" % variants[1]),
			"%s M1 uses its real imported asset folder." % hull_name.capitalize()
		)
	var viking_m0_details := FileAccess.get_md5("res://assets/local_generated/hulls/viking_m0/details.png")
	var viking_m1_details := FileAccess.get_md5("res://assets/local_generated/hulls/viking_m1/details.png")
	_check(viking_m0_details != viking_m1_details, "Viking M1 uses its original M1 texture instead of a yellow M0 tint.")

	loadout.select_weapon("firebird")
	weapon.magazine_rounds = weapon.profile.magazine_capacity - 8
	var partial_rounds := weapon.magazine_rounds
	weapon._recharge_continuous_magazine(0.6, false)
	_check(
		weapon.magazine_rounds > partial_rounds and weapon.magazine_reload_remaining <= 0.0,
		"Firebird recharges smoothly from the remaining energy level."
	)

	loadout.select_weapon("twins")
	_check(
		weapon.profile.projectile_start_tint.g >= 0.84
		and weapon.profile.projectile_end_tint.b >= 0.78,
		"Twins M0 electric blue is visibly lighter."
	)
	loadout.modification = 1
	loadout._apply_loadout()
	_check(
		weapon.profile.projectile_start_tint.b > weapon.profile.projectile_start_tint.r
		and weapon.profile.projectile_end_tint.r >= 0.80,
		"Twins M1 launches light blue and transitions into a lighter purple."
	)

	loadout.select_weapon("railgun")
	_check(
		weapon.profile.beam_duration >= 2.5
		and weapon.profile.beam_spread_multiplier >= 1.18
		and weapon.profile.beam_spread_multiplier <= 1.30,
		"Railgun beam persists longer and unravels with controlled spread after firing."
	)

	courses.select_course(3)
	await _wait(2)
	_check(courses.get_node_or_null("Course_3/SteelworksGround") != null, "Deathmatch uses the dedicated Steelworks Arena map.")
	courses.select_course(4)
	await _wait(2)
	_check(courses.get_node_or_null("Course_4/RouteSplitter") != null, "Convoy Ambush uses the dedicated Reactor Breakout map.")

	modes.select_mode(1)
	await _wait(45)
	var combatants: Array[TankController] = [player, target]
	combatants.append_array(modes._spawned_tanks)
	var teams := {}
	for combatant in combatants:
		teams[combatant.team_id] = true
	_check(teams.size() == 5, "Every Deathmatch combatant has a unique free-for-all team.")
	var bots_target_other_bots := false
	for combatant in combatants:
		if combatant == player:
			continue
		var ai := combatant.get_node_or_null("CombatAI") as CombatBotController
		if ai != null and is_instance_valid(ai._target) and ai._target != player:
			bots_target_other_bots = true
	_check(bots_target_other_bots, "Deathmatch bots actively target one another instead of all focusing the player.")

	var drop := modes._powerups.spawn_now("double_damage")
	await process_frame
	_check(
		drop.get_node_or_null("OriginalParachute/ParachuteCanopy") != null
		and drop._mesh_root.find_child("PropVisual", true, false) != null,
		"Power-up drops use the original Tanki box model, box texture and parachute texture."
	)
	_check(arena.get_node_or_null("HUD/PlayerHealth") is Label, "The HUD shows the player's numeric HP.")

	target.apply_weapon_impact(Vector3(800, 240, 0), Vector3(0, 1.2, 0))
	_check(
		target._weapon_impact_recovery_remaining > 0.6
		and is_equal_approx(target.gravity_scale, target._normal_gravity_scale),
		"Weapon impact gets a natural recovery window without weakening gravity."
	)
	_check(
		is_equal_approx(player.handling.contact_push_speed, 1.75),
		"The validated Viking contact-push target remains approximately 5 km/h."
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
		print("MILESTONE 9 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 9 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
