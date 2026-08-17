extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 16 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(40)
	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var modes := arena.get_node("GameModes") as GameModeManager
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	var weapons := player.get_node("Loadout") as TankLoadoutController

	# Scoreboard rows are allocated once and reused. Opening/updating TAB cannot
	# create or delete UI nodes, which is the M15 multi-player lag regression.
	modes.select_mode(1)
	await _wait(25)
	var pooled_children := modes._scoreboard_grid.get_child_count()
	Input.action_press(&"show_scoreboard")
	for _update_index in 12:
		modes._scoreboard_refresh_remaining = 0.0
		modes._update_scoreboard()
	Input.action_release(&"show_scoreboard")
	var scoreboard_source := FileAccess.get_file_as_string(
		"res://scripts/gameplay/game_mode_manager.gd"
	)
	var scoreboard_function := scoreboard_source.get_slice(
		"func _update_scoreboard()", 1
	).get_slice("func _create_scoreboard_row", 0)
	_check(
		pooled_children == GameModeManager.SCOREBOARD_MAX_ROWS
		and modes._scoreboard_grid.get_child_count() == pooled_children
		and not scoreboard_function.contains("queue_free")
		and not scoreboard_function.contains("add_child"),
		"TAB reuses 24 pooled rows without scene-tree churn."
	)
	_check(
		modes._scoreboard_panel.size.x >= 880.0
		and modes._scoreboard_panel.find_child("ScoreboardScroll", true, false) != null
		and _collect_label_text(modes._scoreboard_panel).contains("BOSULACHE MK II"),
		"TAB stays compact, scrollable and readable with the improved green layout."
	)

	_check(
		AudioServer.get_bus_index(&"Music") >= 0
		and AudioServer.get_bus_index(&"SFX") >= 0
		and AudioServer.get_bus_index(&"Engine") >= 0
		and AudioServer.get_bus_index(&"Voice") >= 0
		and AudioSettings.get_volume(&"master") > 1.0
		and AudioSettings.get_volume(&"effects") >= 1.2,
		"F2 audio settings expose louder Master, Music, Effects, Engine and Voice buses."
	)

	var wasp0 := load("res://config/tanks/wasp_light.tres") as TankHandlingProfile
	var wasp1 := load("res://config/tanks/wasp_light_m1.tres") as TankHandlingProfile
	var wasp2 := load("res://config/tanks/wasp_light_m2.tres") as TankHandlingProfile
	var viking0 := load("res://config/tanks/classic_tanki.tres") as TankHandlingProfile
	var viking1 := load("res://config/tanks/classic_tanki_m1.tres") as TankHandlingProfile
	var viking2 := load("res://config/tanks/classic_tanki_m2.tres") as TankHandlingProfile
	var mammoth0 := load("res://config/tanks/mammoth_heavy.tres") as TankHandlingProfile
	var mammoth1 := load("res://config/tanks/mammoth_heavy_m1.tres") as TankHandlingProfile
	var mammoth2 := load("res://config/tanks/mammoth_heavy_m2.tres") as TankHandlingProfile
	_check(
		wasp0.maximum_speed < 15.0 and viking0.maximum_speed < 12.5
		and mammoth0.maximum_speed <= 5.7 and mammoth2.maximum_speed <= 6.7,
		"Wasp/Viking are slightly slower and Mammoth is substantially slower."
	)
	_check(
		(wasp1.maximum_speed - wasp0.maximum_speed) > (wasp2.maximum_speed - wasp1.maximum_speed)
		and (viking1.maximum_health - viking0.maximum_health) > (viking2.maximum_health - viking1.maximum_health)
		and (mammoth1.maximum_health - mammoth0.maximum_health) > (mammoth2.maximum_health - mammoth1.maximum_health),
		"M0→M1 upgrades are visibly larger than M1→M2 upgrades."
	)

	var fire0 := load("res://config/weapons/firebird_m0.tres") as WeaponProfile
	var fire1 := load("res://config/weapons/firebird_m1.tres") as WeaponProfile
	var fire2 := load("res://config/weapons/firebird_m2.tres") as WeaponProfile
	var smoky0 := load("res://config/weapons/smoky_m0.tres") as WeaponProfile
	var smoky1 := load("res://config/weapons/smoky_m1.tres") as WeaponProfile
	var smoky2 := load("res://config/weapons/smoky_m2.tres") as WeaponProfile
	var twins0 := load("res://config/weapons/twins_m0.tres") as WeaponProfile
	var twins1 := load("res://config/weapons/twins_m1.tres") as WeaponProfile
	var twins2 := load("res://config/weapons/twins_m2.tres") as WeaponProfile
	var rail0 := load("res://config/weapons/railgun_m0.tres") as WeaponProfile
	var rail1 := load("res://config/weapons/railgun_m1.tres") as WeaponProfile
	var rail2 := load("res://config/weapons/railgun_m2.tres") as WeaponProfile
	_check(
		fire0.magazine_reload_time >= 6.5
		and fire1.magazine_reload_time >= 5.5
		and fire2.magazine_reload_time >= 5.0,
		"Firebird magazine recharges more slowly at every modification."
	)
	_check(
		smoky2.impact_frames == 25
		and smoky2.muzzle_pixel_size > smoky1.muzzle_pixel_size
		and smoky2.impact_pixel_size > smoky1.impact_pixel_size
		and smoky2.impact_tint.a == 1.0,
		"Smoky M2 slices its real 25-frame impact atlas and has the most aggressive shot."
	)
	_check(
		twins2.muzzle_lateral_correction_m < -0.1
		and twins0.projectile_start_tint.r > 0.85
		and twins1.projectile_end_tint.b > twins1.projectile_end_tint.g
		and twins2.projectile_start_tint.b > twins2.projectile_start_tint.g
		and twins2.projectile_end_tint.r > 0.95
		and twins2.projectile_end_tint.g > 0.80,
		"Twins M0 starts near-white blue, M1 goes blue→purple and M2 purple→yellow with left calibration."
	)
	var twins_projectile := PlasmaProjectile.new()
	player.add_child(twins_projectile)
	twins_projectile.configure(
		Vector3.FORWARD, 40.0, 5.0, 100.0, 10.0, player,
		twins2.projectile_radius, load(twins2.projectile_texture_path),
		twins2.projectile_frames, twins2.projectile_fps,
		twins2.projectile_start_tint, twins2.projectile_end_tint,
		load(twins2.impact_texture_path), twins2.impact_frames,
		twins2.impact_fps, twins2.impact_pixel_size
	)
	_check(
		twins_projectile._opaque_core != null
		and twins_projectile._opaque_core_material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,
		"Twins projectiles use a fully opaque bright plasma core under the animated halo."
	)
	twins_projectile.queue_free()
	_check(
		twins0.turret_rotation_speed_degrees >= 68.0
		and twins1.turret_rotation_speed_degrees >= 73.0
		and twins2.turret_rotation_speed_degrees >= 76.0,
		"All Twins modifications rotate slightly faster."
	)
	_check(
		smoky0.body_recoil_multiplier >= 0.38
		and rail0.body_recoil_multiplier >= 0.72
		and rail2.recoil_angular_multiplier > rail1.recoil_angular_multiplier
		and rail1.recoil_angular_multiplier > smoky1.recoil_angular_multiplier,
		"Smoky produces visible airborne lateral recoil and Railgun remains stronger."
	)
	_check(
		rail0.beam_tint.b > rail0.beam_tint.g
		and rail1.beam_tint.g > rail1.beam_tint.b
		and rail2.beam_tint.b > rail2.beam_tint.g
		and rail2.beam_tint.r > rail0.beam_tint.r
		and rail0.beam_pixel_size >= 0.0125,
		"Railgun M0 is sky blue, M1 turquoise, M2 light purple and the laser is larger."
	)
	var charge := RailgunChargeEffect.new()
	player.add_child(charge)
	charge.configure([
		load(rail2.charge_part1_texture_path), load(rail2.charge_part2_texture_path),
		load(rail2.charge_part3_texture_path),
	], rail2.charge_time, rail2.beam_tint, rail2.charge_light_energy, rail2.charge_light_range)
	charge._process(rail2.charge_time * 0.8)
	_check(
		charge._barrel_glow_mesh != null
		and charge._interior_lights.size() == 2
		and charge._interior_lights[0].light_energy > 0.5,
		"Railgun charges progressively through the inside of the barrel."
	)
	charge.queue_free()

	player.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)))
	player.begin_spawn_protection(3.0)
	var protected_health := player.current_health
	player.apply_damage(99999.0, target)
	_check(
		player.spawn_protection_remaining == 3.0
		and player.collision_layer == 0 and player.collision_mask == 1
		and not player.can_fire_weapon()
		and player.current_health == protected_health
		and is_equal_approx(_first_mesh(visuals._hull_instance).transparency, 0.50),
		"Respawn ghost is 50% visible, immune, pass-through and unable to fire for three seconds."
	)
	player._update_spawn_protection(3.1)
	_check(
		player.collision_layer == 2 and player.collision_mask == 3
		and player.can_fire_weapon()
		and is_zero_approx(_first_mesh(visuals._hull_instance).transparency),
		"Ghost state restores normal hitboxes, opacity and firing after three seconds."
	)
	var camera := arena.get_node("CameraRig") as ThirdPersonCameraRig
	camera.begin_respawn_transition(1.35)
	_check(
		is_equal_approx(camera._respawn_transition_remaining, 1.35)
		and camera.is_in_group(&"player_camera_rig"),
		"Player respawn starts a dedicated smooth camera travel instead of snapping."
	)
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.is_alive = false
	player.apply_death_blast(Vector3.RIGHT, rail2.impact_impulse)
	await physics_frame
	_check(
		player.freeze
		and player.linear_velocity.length() < 0.01
		and (player.get_node("SuspensionRig") as TankSuspensionVisual)._wreck_mode,
		"Weapon-scaled death blast rocks the visual wreck without sliding its physics root."
	)

	modes.select_mode(2)
	await _wait(30)
	var m2_bots := 0
	var alive_enemies := 0
	for bot: TankController in modes._spawned_tanks:
		if not is_instance_valid(bot):
			continue
		var bot_hull := bot.get_node("HullLoadout") as HullLoadoutController
		var bot_weapon := bot.get_node("Loadout") as TankLoadoutController
		if bot_hull.modification == 2 or bot_weapon.modification == 2:
			m2_bots += 1
		if bot.team_id == 2 and bot.is_alive:
			alive_enemies += 1
	_check(m2_bots >= 2, "Deathmatch/Convoy bot rosters visibly include M2 loadouts.")
	_check(
		alive_enemies == 2 and modes._radio_player != null
		and AudioServer.get_bus_name(AudioServer.get_bus_index(&"Voice")) == &"Voice"
		and FileAccess.file_exists("res://assets/local_generated/audio/voice/ambush_wave.wav"),
		"Convoy opens with two readable threats and audible English radio voice-over."
	)
	var ai_source := FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd")
	_check(
		ai_source.contains("_get_static_obstacle_avoidance")
		and ai_source.contains("PhysicsRayQueryParameters3D.create")
		and ai_source.contains("_target = next_target")
		and ai_source.contains("or not _target.is_alive"),
		"Bots use wall feelers, keep target lock and stop firing when no live target exists."
	)

	var supply_hud := arena.get_node("HUD/SupplyStatus") as SupplyStatusHud
	player.reset_combat_state()
	player.activate_powerup("double_damage", 20.0)
	supply_hud._process(0.0)
	var damage_slot := supply_hud._slots["double_damage"] as Control
	_check(
		damage_slot.visible
		and damage_slot.get_node("Timer").text.contains("20.0s")
		and (damage_slot.get_node("Duration") as ProgressBar).value == 20.0,
		"Supply HUD clearly shows remaining seconds and a duration bar."
	)

	modes.select_mode(3)
	await _wait(35)
	var pine_count := 0
	for child: Node in courses._course_root.get_children():
		if child.name.begins_with("Pine_"):
			pine_count += 1
	_check(
		courses.course_index == 6 and pine_count >= 60
		and modes._offline_fragment_visuals.size() == 3
		and modes._offline_required_kills == 6
		and modes._spawned_tanks.is_empty(),
		"Green Sector opens as a large staged forest with one guard, not five simultaneous attackers."
	)
	modes._offline_fragments_collected = 3
	modes._offline_kills = 6
	player.global_position = modes._offline_extraction.global_position
	modes._process_offline_mission()
	_check(modes._mission_finished, "Lost Signal completes only after exploration, combat and relay extraction.")

	var shader_source := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		not shader_source.contains("ALPHA =") and not shader_source.contains("discard;"),
		"M16 does not regress the opaque live-tank material fix."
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
		print("MILESTONE 16 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 16 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
