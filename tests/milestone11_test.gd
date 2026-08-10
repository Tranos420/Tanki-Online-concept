extends SceneTree


var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 11 arena loads.")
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
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	var suspension := player.get_node("SuspensionRig") as TankSuspensionVisual

	var shader_source := FileAccess.get_file_as_string("res://shaders/classic_tank.gdshader")
	_check(
		shader_source.contains("animated_uv.x +=")
		and not shader_source.contains("animated_uv.y += mix"),
		"Track atlas scrolls horizontally on the original tread axis."
	)
	_check(
		not visuals._hull_track_materials.is_empty()
		and visuals._hull_track_materials[0].get_shader_parameter("animate_track"),
		"The active hull keeps a dedicated animated track surface."
	)
	visuals.set_destroyed_visual(true)
	_check(
		float(visuals._tank_materials[0].get_shader_parameter("destroyed_amount")) >= 0.99,
		"Death burn is an overlay while original hull/turret materials stay bound."
	)
	visuals.set_destroyed_visual(false)

	var recoil_before := player.linear_velocity
	player.apply_weapon_recoil(Vector3(0, 0, 130), Vector3(0, 1.5, -2.0))
	await physics_frame
	_check(
		player._weapon_recoil_stability_remaining > 0.0
		and player.linear_velocity.distance_to(recoil_before) > 0.005,
		"Weapon recoil nudges the hull and starts the anti-tip recovery window."
	)
	suspension._on_weapon_fired(1240.0, -player.global_basis.z)
	_check(
		not "_turret_recoil_pitch" in suspension,
		"Weapon recoil never pitches the turret independently from the hull."
	)

	var loadout := player.get_node("Loadout") as TankLoadoutController
	loadout.select_weapon("railgun")
	var weapon := player.weapon
	_check(
		weapon.profile.beam_duration >= 2.5
		and weapon.profile.beam_spread_multiplier >= 1.18
		and weapon.profile.beam_spread_multiplier <= 1.30,
		"Railgun keeps the long fade with controlled, non-excessive spread."
	)
	var charge := RailgunChargeEffect.new()
	player.add_child(charge)
	charge.configure([
		load(weapon.profile.charge_part1_texture_path),
		load(weapon.profile.charge_part2_texture_path),
		load(weapon.profile.charge_part3_texture_path),
	], 1.0, weapon.profile.beam_tint)
	_check(charge.position.z > 0.0, "Railgun charge is seated slightly inside the muzzle.")
	charge.queue_free()

	var beam := RailgunBeam.new()
	arena.add_child(beam)
	beam.configure(Vector3.ZERO, Vector3(0, 0, -40), load(weapon.profile.beam_texture_path), weapon.profile.beam_pixel_size, weapon.profile.beam_tint, 2.5, 3.2)
	_check(
		beam._core_sprites.size() == 4
		and beam._helix_mesh.mesh.get_surface_count() == 6,
		"Railgun combines two core planes, two blur layers and three woven strands."
	)
	beam.queue_free()

	var drop := modes._powerups.spawn_at("repair_kit", Vector3(0, 9.5, 0))
	await process_frame
	_check(
		drop.kind == "repair_kit"
		and drop._drop_zone != null
		and ResourceLoader.exists("res://assets/local_generated/powerups/repair.jpg")
		and ResourceLoader.exists("res://assets/local_generated/powerups/drop_zones/repair_kit.webp"),
		"Repair Kit uses its original box skin and dedicated drop-zone texture."
	)
	drop.global_position.y = drop.ground_height - 0.1
	drop._physics_process(0.1)
	var canopy := drop.find_child("OriginalParachute", true, false)
	_check(
		canopy != null and canopy.get_parent() == drop,
		"Landing parachute remains owned by the pickup until its collapse completes."
	)
	player.current_health = player.handling.maximum_health * 0.40
	drop._on_body_entered(player)
	_check(
		drop._collected
		and not drop.is_queued_for_deletion()
		and player.get_active_powerups().has("repair_kit")
		and drop._drop_zone._expiring,
		"Pickup flies/fades for two seconds while its icon timer and zone fade begin."
	)
	var damaged_health := player.current_health
	player._update_powerups(1.0)
	_check(player.current_health > damaged_health, "Repair Kit restores health progressively.")
	player.apply_damage(1.0, null)
	_check(
		not player.get_active_powerups().has("repair_kit"),
		"Incoming damage interrupts the active Repair Kit."
	)
	var collected_zone := drop._drop_zone
	await _wait(125)
	_check(
		not is_instance_valid(drop) and not is_instance_valid(collected_zone),
		"Pickup and its drop zone finish their two-second rise/fade without leftovers."
	)
	var supply_hud := arena.get_node_or_null("HUD/SupplyStatus") as SupplyStatusHud
	_check(
		supply_hud != null and supply_hud._slots.size() == 4,
		"HUD contains original icons and timers for all four supplies."
	)

	# Test-track deaths now follow the same explode/deactivate/respawn cycle.
	modes.select_mode(0)
	await _wait(12)
	player.apply_damage(player.current_health + 10.0, target)
	_check(not player.is_alive, "Player enters the destroyed state on lethal damage.")
	await _wait(270)
	_check(player.is_alive and player.visible and not player.freeze, "Player respawns instead of remaining dead.")

	modes.select_mode(2)
	await _wait(28)
	_check(
		modes._generator_visuals.size() == 2
		and modes._convoy_phase == 0,
		"Reactor Breakout starts with two generator zones and phase-one escort."
	)
	modes._convoy.global_position.z = 45.0
	modes._process_convoy_breakout(0.1)
	_check(
		modes._convoy_phase == 1
		and (modes._convoy.get_node("CombatAI") as CombatBotController).movement_locked,
		"Convoy waits at the closed gate for generator capture."
	)
	player.global_position = modes._generator_positions[0]
	modes._ally.global_position = modes._generator_positions[1]
	modes._update_generator_capture(4.1)
	_check(
		modes._convoy_phase == 2,
		"Player and ally can capture both generators and open route selection."
	)
	var gate_barrier := courses._course_root.get_node("SecurityGateBarrier") as StaticBody3D
	_check(gate_barrier.collision_layer == 0 and not gate_barrier.visible, "Captured generators open the physical security gate.")
	player.global_position = Vector3(-10, 0.15, 28)
	modes._update_route_choice(0.1)
	_check(
		modes._route_choice == "short" and modes._convoy_phase == 3,
		"Driving left selects the short dangerous route and its ambush."
	)
	modes._begin_final_stand()
	_check(
		modes._convoy_phase == 4
		and is_instance_valid(modes._juggernaut)
		and is_equal_approx(modes._survival_remaining, 75.0),
		"Final stand spawns the Mammoth Juggernaut and 75-second extraction timer."
	)
	var order_before := modes._ally_order_index
	modes._cycle_ally_order()
	_check(
		modes._ally_order_index != order_before,
		"J cycles the ally between Follow, Defend and Attack orders."
	)

	var death_effect := TankDeathExplosion.new()
	arena.add_child(death_effect)
	await process_frame
	_check(
		death_effect._explosion != null
		and death_effect._shock_wave != null
		and death_effect._smoke != null,
		"Tank death renders explosion, shock wave and smoke flipbooks together."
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
		print("MILESTONE 11 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 11 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
