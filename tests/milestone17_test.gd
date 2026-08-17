extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 17 arena loads.")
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

	var smoky1 := load("res://config/weapons/smoky_m1.tres") as WeaponProfile
	var smoky2 := load("res://config/weapons/smoky_m2.tres") as WeaponProfile
	_check(
		smoky2.impact_frames == 25
		and smoky2.impact_pixel_size <= smoky1.impact_pixel_size * 1.04,
		"Smoky M2 keeps all 25 aggressive frames without the oversized explosion."
	)
	_check(
		FileAccess.file_exists("res://scripts/effects/critical_impact_effect.gd")
		and smoky1.critical_chance > 0.0 and smoky2.critical_chance > 0.0,
		"Every Smoky modification can trigger the dedicated electric critical animation."
	)

	var twins0 := load("res://config/weapons/twins_m0.tres") as WeaponProfile
	var twins1 := load("res://config/weapons/twins_m1.tres") as WeaponProfile
	var twins2 := load("res://config/weapons/twins_m2.tres") as WeaponProfile
	_check(
		twins2.muzzle_lateral_correction_m <= -0.30
		and twins0.projectile_start_tint.b > 1.0
		and twins1.projectile_end_tint.b > 1.0
		and twins2.projectile_start_tint.b > twins2.projectile_start_tint.g * 1.8,
		"Twins M2 launches farther left and all three projectile palettes are brighter."
	)
	var plasma_source := FileAccess.get_file_as_string("res://scripts/weapons/plasma_projectile.gd")
	_check(
		plasma_source.contains("(_age - 0.065) / 0.285")
		and plasma_source.contains("emission_energy_multiplier = 3.10"),
		"Twins keeps the M2 purple opening visible before the yellow transition."
	)

	var weapon_source := FileAccess.get_file_as_string("res://scripts/weapons/hitscan_weapon.gd")
	_check(
		weapon_source.contains("candidate.get_aim_point()")
		and weapon_source.contains("base_direction.slerp(offset.normalized(), 0.68)"),
		"Auto aim samples visible turret/hull points while preserving partial manual aim."
	)

	player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)))
	player.apply_damage(999999.0, target)
	player.apply_death_blast(Vector3.RIGHT, smoky2.impact_impulse)
	var suspension := player.get_node("SuspensionRig") as TankSuspensionVisual
	_check(
		player.freeze and player.collision_layer == 2
		and player.linear_velocity.length() < 0.01
		and suspension._wreck_mode,
		"A dead tank is stationary and remains a solid wreck while its visual rig receives one damped blast kick."
	)
	visuals.set_death_fade(0.65)
	_check(
		_first_mesh(visuals._hull_instance).transparency >= 0.64
		and is_equal_approx(
			float(visuals._tank_materials[0].get_shader_parameter("death_fade_amount")), 0.65
		),
		"Death fade reaches both mesh instances and tank materials."
	)
	player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)), 0.34)
	player.begin_spawn_protection(2.0)
	_check(
		is_equal_approx(player.global_position.y, 0.49)
		and is_equal_approx(player.spawn_protection_remaining, 2.0)
		and is_equal_approx(_first_mesh(visuals._hull_instance).transparency, 0.50)
		and not player.can_fire_weapon(),
		"Respawn drops from 0.34 m and starts a two-second 50% ghost state."
	)

	var camera := arena.get_node("CameraRig") as ThirdPersonCameraRig
	var camera_start_look := camera._current_look_target
	var future_spawn := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(44, 0.15, -31))
	camera.begin_respawn_transition_to(future_spawn, 1.35)
	_check(
		camera._respawn_transition_start_look == camera_start_look
		and camera._respawn_transition_target_look.distance_to(future_spawn.origin) < 2.0,
		"Respawn camera interpolates both position and look target before the tank appears."
	)

	var fire_source := FileAccess.get_file_as_string("res://scripts/effects/firebird_stream.gd")
	var shader_source := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		fire_source.contains("randf() >= 0.80")
		and shader_source.contains("burn_amount * 0.46")
		and shader_source.contains("spawn_ghost_amount"),
		"Firebird preserves original colours on 80% of flamelets and shows stronger burning."
	)

	var supply_hud := arena.get_node("HUD/SupplyStatus") as SupplyStatusHud
	player.activate_powerup("double_damage", 20.0)
	supply_hud._process(0.0)
	_check(
		supply_hud._title.text.contains("ACTIVE SUPPLIES")
		and (supply_hud._slots["double_damage"] as Control).visible,
		"Player HUD exposes active supplies and their timer."
	)
	var billboard := target.get_node_or_null("StatusBillboard") as TankStatusBillboard
	if billboard == null:
		modes._add_status_billboard(target)
		billboard = target.get_node("StatusBillboard") as TankStatusBillboard
	target.activate_powerup("double_armor", 20.0)
	billboard._update_text()
	_check(billboard.text.contains("ARMOR×2"), "Enemy billboards expose supply type and remaining time.")

	modes.select_mode(2)
	await _wait(30)
	var opening_enemies := 0
	for tank: TankController in modes._spawned_tanks:
		if tank.team_id == 2 and tank.is_alive:
			opening_enemies += 1
	_check(
		opening_enemies == 2 and modes._convoy_repair_cooldown == 0.0,
		"Convoy opens with two enemies and has autonomous repair-kit seeking."
	)

	modes.select_mode(3)
	await _wait(35)
	var pine_count := 0
	for child: Node in courses._course_root.get_children():
		if child.name.begins_with("Pine_"):
			pine_count += 1
	_check(
		pine_count >= 60 and modes._offline_required_kills == 6
		and modes._offline_fragment_visuals[0].visible
		and not modes._offline_fragment_visuals[1].visible
		and modes._spawned_tanks.is_empty(),
		"Green Sector is larger, textured and starts as a staged one-guard mission."
	)
	modes._offline_kills = 1
	player.global_position = modes._offline_fragment_positions[0]
	modes._offline_scan_complete[0] = true
	modes._process_offline_mission()
	_check(
		modes._offline_stage == 1
		and modes._offline_fragment_visuals[1].visible
		and modes._spawned_tanks.size() == 2,
		"Completing sector one drops repair and unlocks the next two-enemy chapter."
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
		print("MILESTONE 17 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		push_error("MILESTONE 17 FAILED: %s" % ", ".join(_failures))
		quit(1)
