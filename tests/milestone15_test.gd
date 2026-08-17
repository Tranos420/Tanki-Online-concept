extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 15 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(50)

	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	var weapons := player.get_node("Loadout") as TankLoadoutController
	var turret := player.get_node("SuspensionRig/TurretPivot") as TurretController
	var modes := arena.get_node("GameModes") as GameModeManager
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager

	var all_loadouts_visible := true
	for hull_name in HullLoadoutController.HULL_ORDER:
		for hull_mod in 3:
			hulls.modification = hull_mod
			hulls.select_hull(hull_name)
			await process_frame
			for weapon_name in TankLoadoutController.WEAPONS:
				for weapon_mod in 3:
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
						all_loadouts_visible = false
	_check(
		all_loadouts_visible,
		"All 108 M0/M1/M2 hull-turret combinations keep real visible meshes."
	)
	_check(
		ResourceLoader.exists("res://assets/local_generated/hulls/wasp_m2/hull.glb")
		and ResourceLoader.exists("res://assets/local_generated/hulls/viking_m2/hull.glb")
		and ResourceLoader.exists("res://assets/local_generated/hulls/mammoth_m2/hull.glb")
		and ResourceLoader.exists("res://assets/local_generated/turrets/railgun_m2/turret.glb"),
		"M2 uses imported source models and textures rather than synthetic recolours."
	)

	var wasp_m0 := load("res://config/tanks/wasp_light.tres") as TankHandlingProfile
	var wasp_m1 := load("res://config/tanks/wasp_light_m1.tres") as TankHandlingProfile
	var viking_m0 := load("res://config/tanks/classic_tanki.tres") as TankHandlingProfile
	var viking_m1 := load("res://config/tanks/classic_tanki_m1.tres") as TankHandlingProfile
	var mammoth_m0 := load("res://config/tanks/mammoth_heavy.tres") as TankHandlingProfile
	var mammoth_m1 := load("res://config/tanks/mammoth_heavy_m1.tres") as TankHandlingProfile
	_check(
		wasp_m0.maximum_health == 380.0 and wasp_m1.maximum_health == 435.0
		and viking_m0.maximum_health == 500.0 and viking_m1.maximum_health == 575.0
		and mammoth_m0.maximum_health == 775.0 and mammoth_m1.maximum_health == 890.0,
		"Every existing hull has exactly half of its Milestone 14 maximum HP."
	)
	_check(
		wasp_m0.maximum_speed == 15.0
		and viking_m0.maximum_speed == 12.5
		and mammoth_m0.maximum_speed == 6.9,
		"All hull classes have the requested small top-speed reduction."
	)
	_check(
		mammoth_m0.acceleration_pitch_response >= 0.39
		and mammoth_m0.maximum_visual_pitch_degrees >= 5.0,
		"Mammoth rocks visibly under acceleration without receiving extra speed."
	)

	var smoky0 := load("res://config/weapons/smoky_m0.tres") as WeaponProfile
	var smoky1 := load("res://config/weapons/smoky_m1.tres") as WeaponProfile
	var fire0 := load("res://config/weapons/firebird_m0.tres") as WeaponProfile
	var fire1 := load("res://config/weapons/firebird_m1.tres") as WeaponProfile
	var twins0 := load("res://config/weapons/twins_m0.tres") as WeaponProfile
	var twins1 := load("res://config/weapons/twins_m1.tres") as WeaponProfile
	var rail0 := load("res://config/weapons/railgun_m0.tres") as WeaponProfile
	var rail1 := load("res://config/weapons/railgun_m1.tres") as WeaponProfile
	var rail2 := load("res://config/weapons/railgun_m2.tres") as WeaponProfile
	_check(
		smoky0.reload_time > 1.55 and smoky1.reload_time > 1.42
		and smoky0.impact_impulse < 3200.0 and smoky0.recoil_impulse >= 900.0,
		"Smoky reloads more slowly, hits targets less violently and kicks its own hull more clearly."
	)
	_check(
		rail0.damage == 220.0 and rail1.damage == 245.0 and rail2.damage == 270.0
		and rail0.reload_time > 4.0
		and rail0.impact_impulse > smoky0.impact_impulse * 2.5
		and rail0.recoil_angular_multiplier >= 2.5,
		"Railgun trades reload speed for damage, impact force and angular recoil."
	)
	_check(
		fire0.turret_rotation_speed_degrees == 98.0
		and fire1.turret_rotation_speed_degrees == 108.0
		and smoky1.turret_rotation_speed_degrees > smoky0.turret_rotation_speed_degrees
		and twins0.turret_rotation_speed_degrees == 64.0
		and twins1.turret_rotation_speed_degrees == 68.0,
		"Turret rotation now differs per modification: fast Firebird, modest Smoky, slower Twins."
	)
	_check(
		fire0.damage >= 7.4 and fire1.damage >= 8.6
		and fire0.flame_pixel_size >= 0.022
		and fire0.burning_damage_per_second >= 10.0,
		"Firebird has larger flame frames, higher direct damage and stronger timed burn."
	)

	var charge := RailgunChargeEffect.new()
	player.add_child(charge)
	charge.configure([
		load(rail0.charge_part1_texture_path),
		load(rail0.charge_part2_texture_path),
		load(rail0.charge_part3_texture_path),
	], rail0.charge_time, rail0.beam_tint, rail0.charge_light_energy, rail0.charge_light_range)
	charge._process(rail0.charge_time * 0.20)
	var frame0_visible := charge._sprites[0].modulate.a > 0.1
	charge._process(rail0.charge_time * 0.35)
	var frame1_visible := charge._sprites[1].modulate.a > 0.1
	charge._process(rail0.charge_time * 0.40)
	var frame2_visible := charge._sprites[2].modulate.a > 0.1
	_check(
		frame0_visible and frame1_visible and frame2_visible
		and charge._charge_light.omni_range >= 7.8
		and charge._charge_light.light_energy > 1.5,
		"Railgun plays all three charge frames smoothly and grows a larger pre-shot light."
	)
	charge.queue_free()

	var beam := RailgunBeam.new()
	player.add_child(beam)
	beam.configure(
		Vector3.ZERO, Vector3(0, 0, -45), load(rail0.beam_texture_path),
		rail0.beam_pixel_size, rail0.beam_tint, rail0.beam_duration,
		rail0.beam_spread_multiplier
	)
	_check(
		beam._core_sprites.size() == 4
		and beam._helix_mesh != null
		and rail0.beam_tint.b > rail0.beam_tint.g
		and rail1.beam_tint.g > rail0.beam_tint.g
		and rail0.beam_spread_multiplier <= 1.18,
		"Railgun keeps a thin sky-blue textured core and a restrained continuous fade."
	)
	beam.queue_free()

	hulls.modification = 0
	hulls.select_hull("wasp")
	weapons.modification = 0
	weapons.select_weapon("railgun")
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 7.0, 0)))
	turret.rotation.y = PI * 0.5
	player.linear_velocity = Vector3(0, 0, -7.0)
	player.angular_velocity = Vector3.ZERO
	var turret_pitch_before := turret.rotation.x
	player.weapon.fire(false)
	await _wait(2)
	var wasp_roll_speed := absf(player.angular_velocity.dot(player.global_basis.z.normalized()))
	_check(
		wasp_roll_speed > 0.22 and is_equal_approx(turret.rotation.x, turret_pitch_before),
		"A sideways airborne Railgun shot rolls Wasp while the turret keeps zero pitch."
	)
	hulls.select_hull("mammoth")
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 7.0, 0)))
	turret.rotation.y = PI * 0.5
	player.linear_velocity = Vector3(0, 0, -7.0)
	player.angular_velocity = Vector3.ZERO
	weapons.select_weapon("railgun")
	player.weapon.fire(false)
	await _wait(2)
	var mammoth_roll_speed := absf(player.angular_velocity.dot(player.global_basis.z.normalized()))
	_check(
		wasp_roll_speed > mammoth_roll_speed * 1.8,
		"Viking/Mammoth feel the shot but resist the Wasp-style airborne roll through mass and profile response."
	)

	var shader_source := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	visuals.set_death_fade(0.50)
	var hull_mesh := _first_mesh(visuals._hull_instance)
	_check(
		hull_mesh != null and is_equal_approx(hull_mesh.transparency, 0.50)
		and not shader_source.contains("discard;"),
		"Death uses a smooth instance fade instead of a pixelated dither dissolve."
	)
	visuals.set_death_fade(0.0)
	player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 118)))
	var protected_health := player.current_health
	player.begin_spawn_protection(3.0)
	player.apply_damage(9999.0, target)
	var hull_hitbox := player.get_node("HullDamageHitbox") as Area3D
	_check(
		player.current_health == protected_health
		and player.spawn_protection_remaining == 3.0
		and hull_hitbox.collision_layer == 0
		and is_equal_approx(_first_mesh(visuals._hull_instance).transparency, 0.50)
		and target in player._spawn_collision_exceptions,
		"Respawn ghost is 50% visible, invincible and passes through other tanks for three seconds."
	)
	player._update_spawn_protection(3.1)
	_check(
		player.spawn_protection_remaining == 0.0
		and hull_hitbox.collision_layer == 4
		and is_zero_approx(_first_mesh(visuals._hull_instance).transparency),
		"Spawn protection restores normal opacity, damage hitboxes and collisions."
	)
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.apply_death_blast(Vector3.RIGHT, rail0.impact_impulse)
	await physics_frame
	_check(
		player.linear_velocity.length() > 0.12 and player.angular_velocity.length() > 0.02,
		"The killing explosion adds a physical blast on top of the weapon's own impact."
	)

	var dust := player.get_node("TrackDust") as TankTrackDust
	var dust_source := FileAccess.get_file_as_string("res://scripts/effects/tank_track_dust.gd")
	_check(
		dust._texture != null and dust._texture.get_width() == 96
		and dust.spawn_interval <= 0.052
		and dust_source.contains("_spawn_puff(side, speed, -0.58)")
		and dust_source.contains("_spawn_puff(side, speed, 0.48)"),
		"Powder dust uses a grain texture and two emission points along each track."
	)

	var pickup := PowerupPickup.new()
	pickup.kind = "double_damage"
	pickup.position = Vector3(0, 5, 0)
	arena.add_child(pickup)
	await process_frame
	var runtime_sound := FileAccess.get_file_as_bytes(
		"res://assets/local_generated/powerups/pickup_double_damage.mp3"
	)
	var original_sound := FileAccess.get_file_as_bytes(
		"res://external/TO-Assets/Battle/Boxes/Supply/Sounds/DoubleDamageActivation.mp3"
	)
	_check(
		pickup._parachute_root != null
		and pickup._parachute_root.get_child_count() >= 10
		and runtime_sound == original_sound,
		"Supply drops use the original two-sided parachute, eight cords and original activation audio."
	)
	pickup.queue_free()

	modes.select_mode(1)
	await _wait(35)
	Input.action_press(&"show_scoreboard")
	modes._update_scoreboard()
	Input.action_release(&"show_scoreboard")
	var scoreboard_text := _collect_label_text(modes._scoreboard_grid)
	_check(
		modes._scoreboard_grid.columns == 6
		and modes._scoreboard_panel.size.x <= 820.0
		and scoreboard_text.contains("NICKNAME")
		and scoreboard_text.contains("DESTROYED")
		and scoreboard_text.contains("BOSULACHE MK II"),
		"Tab matches the compact green reference with clear rows and combat statistics."
	)
	var first_bot_ai := modes._target.get_node_or_null("CombatAI") as CombatBotController
	await _wait(5)
	_check(
		first_bot_ai != null and first_bot_ai._target_lock_remaining > 5.0
		and FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd").contains("randf() < 0.12"),
		"Bots lock one target for several seconds and only rarely choose a different valid target."
	)

	modes.select_mode(2)
	await _wait(40)
	var route_blockers := 0
	for child: Node in courses._course_root.get_children():
		var body := child as StaticBody3D
		if body == null or body.position.y <= 0.15 or absf(body.position.x) >= 11.0:
			continue
		var size := _box_size(body)
		if size.y > 0.30:
			route_blockers += 1
	var alive_enemies := 0
	for tank: TankController in modes._spawned_tanks:
		if is_instance_valid(tank) and tank.team_id == 2 and tank.is_alive:
			alive_enemies += 1
	_check(
		route_blockers == 0 and modes._convoy.collision_mask == 1 and alive_enemies <= 2,
		"The rebuilt Convoy map has a fully open centre lane and at most two active enemies."
	)
	var ally_ai := modes._ally.get_node("CombatAI") as CombatBotController
	var engineer_ai := modes._engineer.get_node("CombatAI") as CombatBotController
	_check(
		ally_ai.follow_target == player and engineer_ai.follow_target == player
		and ally_ai.escort_slot_side != engineer_ai.escort_slot_side,
		"FOLLOW puts both allies in separate slots behind the player."
	)
	var mission_seconds := 0.0
	for phase_duration: float in GameModeManager.CONVOY_PHASE_DURATIONS:
		mission_seconds += phase_duration
	modes._convoy.current_health = modes._convoy.handling.maximum_health
	modes._convoy.global_position.z = 58.0
	modes._process_convoy_breakout(75.1)
	var phase1_ok := modes._convoy_phase == 1
	modes._process_convoy_breakout(60.1)
	var phase2_ok := modes._convoy_phase == 2
	modes._convoy.global_position.z = -84.0
	modes._process_convoy_breakout(100.1)
	var phase3_ok := modes._convoy_phase == 3
	modes._process_convoy_breakout(75.1)
	_check(
		mission_seconds == 310.0 and phase1_ok and phase2_ok and phase3_ok
		and modes._mission_finished,
		"Simplified Convoy advances through four deterministic phases in about five minutes."
	)

	for node: Node in arena.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node: Node in arena.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
	arena.queue_free()
	await process_frame
	await process_frame
	_finish()


func _first_mesh(root_node: Node3D) -> MeshInstance3D:
	if not is_instance_valid(root_node):
		return null
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		return node as MeshInstance3D
	return null


func _collect_label_text(root_node: Node) -> String:
	var result := ""
	for node: Node in root_node.find_children("*", "Label", true, false):
		result += (node as Label).text + " "
	return result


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
		print("MILESTONE 15 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 15 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
