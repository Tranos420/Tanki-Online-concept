extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 10 arena loads.")
	if packed == null:
		_finish()
		return
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(40)

	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	var loadout := player.get_node("Loadout") as TankLoadoutController
	var weapon := player.weapon
	var modes := arena.get_node("GameModes") as GameModeManager

	_check(
		player.handling.moving_turn_speed_degrees >= 98.0
		and player.handling.moving_track_mix >= 0.78,
		"Viking turns tightly while accelerating instead of drawing a wide arc."
	)
	_check(
		player.handling.acceleration <= 4.8
		and player.handling.reverse_acceleration > player.handling.acceleration
		and player.handling.throttle_reverse_fade < player.handling.throttle_fade_in,
		"Forward acceleration is calmer, reverse is stronger and direction changes remain smoothed."
	)
	_check(
		player.handling.coast_deceleration >= 5.0
		and player.handling.landing_momentum_retention >= 0.90,
		"Throttle release settles sooner without sacrificing ramp landing momentum."
	)
	_check(
		is_equal_approx(player.handling.contact_push_speed, 1.75),
		"Viking contact pushing keeps the validated approximately 5 km/h target."
	)

	for hull_name in ["wasp", "viking", "mammoth"]:
		hulls.select_hull(hull_name)
		await process_frame
		_check(
			not visuals._hull_track_materials.is_empty(),
			"%s M0 exposes an animated track material." % hull_name.capitalize()
		)
		hulls.modification = 1
		hulls._apply_loadout()
		await process_frame
		_check(
			not visuals._hull_track_materials.is_empty(),
			"%s M1 exposes an animated track material." % hull_name.capitalize()
		)
		hulls.modification = 0
	hulls.select_hull("viking")

	var drop := modes._powerups.spawn_now("double_damage")
	await process_frame
	var prop_root := drop.find_child("PropVisualRoot", true, false) as Node3D
	_check(
		prop_root != null
		and prop_root.scale.x <= 0.011
		and (prop_root.get_parent() as Node3D).scale.x >= 0.99,
		"Original 3DS power-up box is normalized to metre scale."
	)
	_check(
		drop.get_node_or_null("OriginalParachute/ParachuteCanopy") != null
		and drop.get_node_or_null("OriginalParachute/ParachuteCanopyInside") != null,
		"Parachute uses the original outside and inside Tanki textures."
	)

	loadout.modification = 0
	loadout.select_weapon("firebird")
	_check(
		weapon.profile.flame_pixel_size <= 0.0191,
		"Firebird maximum flame is smaller without changing its magazine logic."
	)
	loadout.select_weapon("twins")
	_check(
		weapon.profile.turret_rotation_speed_degrees >= 74.0
		and weapon.profile.projectile_start_tint.g >= 0.94,
		"Twins rotates faster and fires a lighter electric blue."
	)
	loadout.select_weapon("railgun")
	_check(
		weapon.profile.pierces_tanks
		and weapon.profile.beam_duration >= 2.5
		and weapon.profile.beam_spread_multiplier >= 1.18
		and weapon.profile.beam_spread_multiplier <= 1.30,
		"Railgun pierces aligned tanks and unravels with controlled 2.5-second spread."
	)
	_check(
		weapon.profile.body_recoil_multiplier >= 0.24,
		"Railgun recoil gives the hull a clearly readable backward nudge."
	)

	# Put two enemies on the same clear runway line and fire directly. Both must
	# take damage, while ordinary world geometry remains the terminal collider.
	player.team_id = 1
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 32)))
	target.team_id = 2
	target.controller_enabled = false
	target.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 10)))
	var extra := (load("res://scenes/tank/tank.tscn") as PackedScene).instantiate() as TankController
	extra.player_control = false
	extra.controller_enabled = false
	extra.team_id = 3
	arena.add_child(extra)
	extra.reset_combat_state(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, -10)))
	await _wait(12)
	var target_health := target.current_health
	var extra_health := extra.current_health
	weapon.cooldown_remaining = 0.0
	weapon.fire(false)
	await _wait(2)
	_check(
		target.current_health < target_health and extra.current_health < extra_health,
		"One Railgun shot damages two aligned enemy tanks."
	)
	var beams := arena.find_children("*", "RailgunBeam", true, false)
	_check(
		not beams.is_empty()
		and (beams[0] as RailgunBeam)._helix_mesh.mesh.get_surface_count() == 6,
		"Railgun discharge contains three crossed helical strands around its core."
	)

	modes.select_mode(1)
	await _wait(45)
	var bots: Array[TankController] = [target]
	bots.append_array(modes._spawned_tanks)
	var avoidance_works := false
	if bots.size() >= 2:
		bots[1].global_position = bots[0].global_position + Vector3(2.2, 0.0, 0.0)
		var ai := bots[0].get_node_or_null("CombatAI") as CombatBotController
		avoidance_works = ai != null and ai._get_tank_avoidance().length() > 0.5
	_check(avoidance_works, "Bots steer apart before they can form a blocked pile-up.")

	_check(
		ResourceLoader.exists("res://assets/local_generated/death/explosion.png")
		and ResourceLoader.exists("res://assets/local_generated/death/shock_wave.png")
		and ResourceLoader.exists("res://assets/local_generated/death/smoke.png")
		and ResourceLoader.exists("res://assets/local_generated/death/dead.jpg")
		and ResourceLoader.exists("res://assets/local_generated/death/explosion-tnk.mp3"),
		"Tank death uses the complete original Tanki explosion asset set."
	)
	var death_effect := TankDeathExplosion.new()
	arena.add_child(death_effect)
	await process_frame
	_check(
		death_effect._explosion != null
		and death_effect._explosion.hframes == 17
		and death_effect._smoke.hframes == 20,
		"Tank death flipbooks use their original frame counts."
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
		print("MILESTONE 10 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 10 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
