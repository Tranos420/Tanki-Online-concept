extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 12 arena loads.")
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
	var suspension := player.get_node("SuspensionRig") as TankSuspensionVisual
	var turret_visual := player.get_node("SuspensionRig/TurretPivot/TurretVisual") as Node3D
	var turret_rotation_before := turret_visual.rotation
	suspension._on_weapon_fired(1240.0, -player.global_basis.z)
	await _wait(20)
	_check(
		turret_visual.rotation.is_equal_approx(turret_rotation_before),
		"Firing never pitches or lifts the turret independently from the hull."
	)
	var suspension_source := FileAccess.get_file_as_string("res://scripts/tanks/tank_suspension_visual.gd")
	_check(
		not suspension_source.contains("_turret_recoil_pitch")
		and not suspension_source.contains("_turret_recoil_velocity"),
		"The old vertical turret-recoil state is removed, not merely set to zero."
	)
	_check(
		player.get_node_or_null("TrackDust") is TankTrackDust
		and ResourceLoader.exists("res://scripts/effects/track_dust_puff.gd"),
		"Every tank scene owns a grounded soft track-dust emitter."
	)

	var smoky_m0 := load("res://config/weapons/smoky_m0.tres") as WeaponProfile
	var smoky_m1 := load("res://config/weapons/smoky_m1.tres") as WeaponProfile
	_check(
		is_equal_approx(smoky_m0.critical_chance, 0.12)
		and is_equal_approx(smoky_m1.critical_chance, 0.12)
		and smoky_m0.critical_damage_multiplier == 2.0,
		"Smoky M0/M1 have an exact 12 percent double-damage critical chance."
	)
	var firebird := load("res://config/weapons/firebird_m0.tres") as WeaponProfile
	_check(
		firebird.burning_damage_per_second > 0.0 and firebird.burning_duration >= 3.0,
		"Firebird exposure applies a timed burning damage profile."
	)
	var health_before_burn := target.current_health
	target.apply_burning(10.0, 3.4, player)
	target._update_burning(0.5)
	var target_visuals := target.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	_check(
		target.current_health < health_before_burn
		and float(target_visuals._tank_materials[0].get_shader_parameter("burn_amount")) > 0.0,
		"Burning damages over time and gives the exposed tank a red-hot material overlay."
	)
	target.reset_combat_state(target.global_transform)

	var rail_m0 := load("res://config/weapons/railgun_m0.tres") as WeaponProfile
	var rail_m1 := load("res://config/weapons/railgun_m1.tres") as WeaponProfile
	_check(
		rail_m0.damage == 165.0 and rail_m1.damage == 185.0,
		"Railgun M0/M1 use the stronger 165/185 damage tune."
	)
	_check(
		rail_m0.beam_duration >= 2.5
		and rail_m0.beam_spread_multiplier <= 1.85
		and rail_m1.beam_spread_multiplier <= 1.9,
		"Railgun keeps its long fade while the visual spread stays restrained."
	)
	var wasp := load("res://config/tanks/wasp_light.tres") as TankHandlingProfile
	_check(wasp.weapon_impact_response <= 0.70, "Wasp receives a reduced physical kick without reducing weapon damage.")

	var muzzle := player.get_node("SuspensionRig/TurretPivot/MuzzlePoint/MuzzleFlash") as MuzzleFlash
	_check(muzzle._shot_light != null, "All turret shots have a dynamic muzzle light source.")
	var loadout := player.get_node("Loadout") as TankLoadoutController
	loadout.select_weapon("railgun")
	player.weapon._start_charge()
	await process_frame
	_check(
		player.weapon._railgun_charge_effect != null
		and player.weapon._railgun_charge_effect._charge_light != null,
		"Railgun charge uses the three textures plus a growing dynamic light."
	)
	player.weapon._cancel_charge_effect()
	var beam := RailgunBeam.new()
	arena.add_child(beam)
	beam.configure(Vector3.ZERO, Vector3(0, 0, -30), load(rail_m0.beam_texture_path), rail_m0.beam_pixel_size, rail_m0.beam_tint, 2.5, rail_m0.beam_spread_multiplier)
	_check(
		beam._helix_mesh != null and beam._core_sprites.size() == 4 and beam._beam_lights.size() == 3,
		"Railgun renders a central textured core, three surrounding strands, blur and beam lighting."
	)

	var sound_paths: Dictionary = PowerupPickup.PICKUP_SOUND_PATHS
	var unique_sounds: Dictionary = {}
	for kind: String in sound_paths:
		unique_sounds[sound_paths[kind]] = true
	_check(
		unique_sounds.size() == 4
		and ResourceLoader.exists(sound_paths["double_damage"])
		and ResourceLoader.exists(sound_paths["double_armor"])
		and ResourceLoader.exists(sound_paths["speed_boost"])
		and ResourceLoader.exists(sound_paths["repair_kit"]),
		"Damage, armor, speed and repair supplies each play a dedicated sound asset."
	)
	var death_shader := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		death_shader.contains("destroyed_pattern * 1.12")
		and not death_shader.contains("intact_surface * burned_surface"),
		"Destroyed tanks show the dedicated cracked-rust paint instead of turning black."
	)

	modes.select_mode(2)
	await _wait(40)
	_check(
		modes._convoy != null
		and modes._convoy.get_node_or_null("ReactorBeacon") != null
		and modes._convoy.get_node_or_null("CombatAI") != null,
		"Convoy Ambush visibly marks and drives the reactor tank from its reactor point."
	)
	_check(
		modes._powerups.spawn_points.size() == 8
		and modes._powerups.spawn_points.has(Vector3(0, 0, 84)),
		"Convoy supplies use eight authored clear drop points instead of wall coordinates."
	)
	var player_respawn := modes._get_convoy_respawn_transform(player)
	_check(
		player_respawn.origin.distance_to(modes._convoy.global_position) < 15.0,
		"Player respawns beside the current reactor position instead of back at mission start."
	)
	var enemy: TankController
	for tank: TankController in modes._spawned_tanks:
		if tank.team_id == 2 and tank != modes._juggernaut:
			enemy = tank
			break
	_check(enemy != null, "Convoy Ambush begins with a multi-role enemy ambush.")
	if enemy != null:
		var enemy_respawn := modes._get_convoy_respawn_transform(enemy)
		_check(
			enemy_respawn.origin.z < modes._convoy.global_position.z,
			"Enemy reinforcements respawn ahead of the moving reactor."
		)
		enemy.apply_damage(enemy.current_health + 100.0, player)
		await _wait(390)
		_check(enemy.is_alive, "Killed Convoy enemies respawn and rejoin the fight.")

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
		print("MILESTONE 12 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 12 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
