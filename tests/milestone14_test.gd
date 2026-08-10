extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 14 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(45)

	var player := arena.get_node("Player") as TankController
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	var weapons := player.get_node("Loadout") as TankLoadoutController
	var suspension := player.get_node("SuspensionRig") as TankSuspensionVisual
	var modes := arena.get_node("GameModes") as GameModeManager
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager

	var shader_source := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		shader_source.contains("discard;")
		and not shader_source.contains("ALPHA =")
		and shader_source.contains("cull_disabled"),
		"Tank materials stay in the opaque depth pass and use dither only for death fade."
	)

	var loadout_visibility_ok := true
	for hull_name in HullLoadoutController.HULL_ORDER:
		for hull_mod in 2:
			hulls.modification = hull_mod
			hulls.select_hull(hull_name)
			await process_frame
			for weapon_name in TankLoadoutController.WEAPONS:
				for weapon_mod in 2:
					weapons.modification = weapon_mod
					weapons.select_weapon(weapon_name)
					await process_frame
					var summary := visuals.get_visible_mesh_summary()
					if (
						int(summary["hull_meshes"]) <= 0
						or int(summary["turret_meshes"]) <= 0
						or int(summary["hull_materials"]) <= 0
						or int(summary["turret_materials"]) <= 0
					):
						loadout_visibility_ok = false
	_check(
		loadout_visibility_ok,
		"All 48 hull/turret M0-M1 combinations keep visible meshes and live materials."
	)

	var wasp := load("res://config/tanks/wasp_light.tres") as TankHandlingProfile
	var viking := load("res://config/tanks/classic_tanki.tres") as TankHandlingProfile
	var mammoth := load("res://config/tanks/mammoth_heavy.tres") as TankHandlingProfile
	_check(
		wasp.moving_turn_speed_degrees == 130.0
		and viking.moving_turn_speed_degrees == 108.0
		and mammoth.moving_turn_speed_degrees == 60.0,
		"Moving turn speeds sit between the too-wide M12 and too-tight M13 tunes."
	)

	weapons.modification = 0
	weapons.select_weapon("firebird")
	_check(
		player.weapon.profile.flame_pixel_size >= 0.0172
		and player.weapon.profile.flame_pixel_size < 0.019,
		"Firebird's largest atlas frames are slightly larger without returning to the oversized cone."
	)
	weapons.select_weapon("twins")
	var plasma_source := FileAccess.get_file_as_string("res://scripts/weapons/plasma_projectile.gd")
	_check(
		plasma_source.contains("_light.light_energy = 0.68")
		and plasma_source.contains("_sprite.modulate.a *= 0.78"),
		"Twins projectile glow is visibly dimmer in both light and sprite layers."
	)
	weapons.select_weapon("smoky")
	var flash := player.get_node("SuspensionRig/TurretPivot/MuzzlePoint/MuzzleFlash") as MuzzleFlash
	_check(
		flash._shot_light.omni_range <= 5.2
		and player.weapon.profile.muzzle_tint.a <= 0.88,
		"Smoky flash no longer washes out the turret."
	)

	hulls.modification = 0
	hulls.select_hull("wasp")
	weapons.select_weapon("smoky")
	suspension.reset_motion_state()
	player.linear_velocity = Vector3.ZERO
	player.weapon.fire(false)
	var smoky_rock := absf(suspension._pitch_velocity)
	weapons.select_weapon("railgun")
	suspension.reset_motion_state()
	player.linear_velocity = Vector3.ZERO
	var turret_pitch_before: float = (
		player.get_node("SuspensionRig/TurretPivot") as Node3D
	).rotation.x
	player.weapon.fire(false)
	var rail_rock := absf(suspension._pitch_velocity)
	await physics_frame
	var rail_speed := player.linear_velocity.length()
	_check(
		rail_rock > smoky_rock * 1.45
		and rail_speed > 0.20,
		"Railgun gives Wasp a readable backward nudge and stronger whole-hull rocking."
	)
	_check(
		is_equal_approx(
			player.get_node("SuspensionRig/TurretPivot").rotation.x,
			turret_pitch_before
		),
		"Railgun recoil still never pitches the turret independently."
	)
	_check(
		player.weapon.profile.beam_spread_multiplier <= 1.24,
		"Railgun's textured fade stays narrow instead of exploding into a broad ribbon."
	)

	courses.select_course(5)
	var bridge := courses._course_root.get_node_or_null("ParkourBridge") as StaticBody3D
	var table_top := courses._course_root.get_node_or_null("TableTop") as StaticBody3D
	_check(
		bridge != null
		and table_top != null
		and _box_size(bridge).x >= 24.0
		and courses._course_root.get_node_or_null("BridgeApproachEasy") != null
		and courses._course_root.get_node_or_null("FinishChicaneLeft") != null,
		"Parkour is a four-section course with a real tabletop, split approach, wide bridge and finish chicane."
	)

	modes.select_mode(2)
	await _wait(40)
	var ally_ai := modes._ally.get_node("CombatAI") as CombatBotController
	var engineer_ai := modes._engineer.get_node("CombatAI") as CombatBotController
	_check(
		ally_ai.follow_target == player
		and engineer_ai.follow_target == player
		and ally_ai.escort_slot_side != engineer_ai.escort_slot_side,
		"FOLLOW anchors both allies to separate formation slots behind the player."
	)
	_check(
		modes._convoy.collision_mask == 1
		and courses._course_root.get_node_or_null("RouteSplitter") != null,
		"The reactor keeps arena collision but cannot be roadblocked by tank hulls."
	)
	modes._set_convoy_hold(true)
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(25, 0.15, 69)))
	var old_ally_distance := modes._ally.global_position.distance_to(player.global_position)
	await _wait(300)
	var new_ally_distance := modes._ally.global_position.distance_to(player.global_position)
	_check(
		new_ally_distance < old_ally_distance - 4.0,
		"An allied tank closes distance after the player moves instead of chasing a remote enemy."
	)

	Input.action_press(&"show_scoreboard")
	modes._update_scoreboard()
	Input.action_release(&"show_scoreboard")
	var scoreboard_text := ""
	for child: Node in modes._scoreboard_grid.get_children():
		if child is Label:
			scoreboard_text += (child as Label).text + " "
	_check(
		modes._scoreboard_grid.columns == 7
		and scoreboard_text.contains("ECHIPĂ")
		and scoreboard_text.contains("TRANOS420")
		and scoreboard_text.contains("DORU MECANICU'"),
		"Tab uses a real seven-column grid and readable named combatants."
	)

	for node: Node in arena.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node: Node in arena.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
	arena.queue_free()
	await process_frame
	await process_frame
	_finish()


func _box_size(body: StaticBody3D) -> Vector3:
	for child: Node in body.get_children():
		if child is MeshInstance3D:
			var box := (child as MeshInstance3D).mesh as BoxMesh
			if box != null:
				return box.size
	return Vector3.ZERO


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
		print("MILESTONE 14 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 14 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
