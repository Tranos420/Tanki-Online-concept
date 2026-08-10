extends SceneTree

var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 8 arena loads.")
	var arena := packed.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(30)
	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var modes := arena.get_node("GameModes") as GameModeManager
	var camera := arena.get_node("CameraRig") as ThirdPersonCameraRig
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	var loadout := player.get_node("Loadout") as TankLoadoutController
	var weapon := player.get_node("SuspensionRig/TurretPivot/Weapon") as HitscanWeapon
	var muzzle_flash := player.get_node("SuspensionRig/TurretPivot/MuzzlePoint/MuzzleFlash") as MuzzleFlash

	_check(modes.MODE_NAMES.size() == 3, "G exposes test tracks, Deathmatch and Convoy Ambush.")
	_check(camera.zoom_speed >= 4.0, "Q/E camera orbit responds faster than Milestone 7.")
	_check(
		player.get_node_or_null("HullDamageHitbox") is TankDamageHitbox
		and player.get_node_or_null("SuspensionRig/TurretPivot/TurretDamageHitbox") is TankDamageHitbox,
		"Hull and rotating turret have separate damage hitboxes."
	)

	hulls.modification = 1
	hulls.select_hull("viking")
	await _wait(3)
	_check(
		player.handling.hull_id == "viking_m1"
		and player.handling.maximum_speed > 13.1
		and player.get_node("SuspensionRig/TankVisuals").status.contains("M1"),
		"B switches Viking to a functional and visibly distinct M1 hull profile."
	)
	hulls.modification = 0
	hulls.select_hull("mammoth")
	loadout.modification = 0
	loadout.select_weapon("smoky")
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 5)))
	target.set_world_spawn(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, -8)))
	await _wait(8)
	var base_direction := -weapon.muzzle_point.global_basis.z.normalized()
	var auto_direction := weapon._resolve_auto_aim(base_direction)
	var base_horizontal := Vector2(base_direction.x, base_direction.z).normalized()
	var auto_horizontal := Vector2(auto_direction.x, auto_direction.z).normalized()
	_check(
		auto_direction.y < base_direction.y - 0.015
		and base_horizontal.dot(auto_horizontal) > 0.999,
		"Auto aim corrects Mammoth height vertically without stealing horizontal aim."
	)
	var health_before := target.current_health
	var turret_hitbox := target.get_node("SuspensionRig/TurretPivot/TurretDamageHitbox") as TankDamageHitbox
	turret_hitbox.apply_damage(50.0, player)
	_check(target.current_health < health_before - 50.0, "Turret hitbox forwards damage with a small zone bonus.")

	player.activate_powerup("double_damage")
	player.activate_powerup("double_armor")
	player.activate_powerup("speed_boost")
	_check(player.damage_multiplier == 2.0, "Double Damage applies a real 2x outgoing multiplier.")
	_check(player.armor_multiplier == 0.5, "Double Armor halves incoming damage.")
	_check(player.speed_multiplier == 1.2, "Speed Boost increases top speed by exactly 20 percent.")

	loadout.select_weapon("firebird")
	weapon.magazine_rounds = maxi(weapon.profile.magazine_capacity - 5, 1)
	weapon.magazine_reload_remaining = 0.0
	var partial_rounds := weapon.magazine_rounds
	weapon._recharge_continuous_magazine(1.0, false)
	_check(
		weapon.magazine_rounds > partial_rounds
		and weapon.magazine_reload_remaining <= 0.0,
		"Firebird regenerates a partial magazine without visually emptying it first."
	)
	loadout.select_weapon("twins")
	await _wait(2)
	_check(
		muzzle_flash.texture == null
		and weapon._firebird_stream != null
		and not weapon._firebird_stream.emitting,
		"Switching Firebird to Twins clears the stray flame/laser muzzle texture."
	)
	_check(
		weapon.profile.projectile_start_tint.b > weapon.profile.projectile_start_tint.r
		and weapon.profile.projectile_end_tint.b > weapon.profile.projectile_end_tint.r,
		"Twins M0 stays electrically blue throughout its animation."
	)

	modes.select_mode(1)
	await _wait(35)
	_check(modes.mode_index == 1 and modes._spawned_tanks.size() == 3, "Deathmatch spawns four enemy roles including the scene target.")
	_check(
		target.get_node_or_null("CombatAI") is CombatBotController
		and modes._powerups.enabled,
		"Deathmatch enables combat AI and random supply drops."
	)
	var first_enemy := modes._spawned_tanks[0]
	var enemy_start := first_enemy.global_position
	await _wait(90)
	_check(first_enemy.global_position.distance_to(enemy_start) > 0.25, "Deathmatch bots navigate toward combat instead of standing still.")
	var score_before := modes.player_score
	target.apply_damage(100000.0, player)
	await _wait(2)
	_check(modes.player_score == score_before + 1, "Deathmatch awards a point and starts respawn after a kill.")
	var damage_box := modes._powerups.spawn_now("double_damage")
	var armor_box := modes._powerups.spawn_now("double_armor")
	var speed_box := modes._powerups.spawn_now("speed_boost")
	_check(
		damage_box.kind == "double_damage"
		and armor_box.kind == "double_armor"
		and speed_box.kind == "speed_boost",
		"Random drop system provides Double Damage, Double Armor and Speed Boost crates."
	)

	modes.select_mode(2)
	await _wait(35)
	_check(
		modes.mode_index == 2
		and is_instance_valid(modes._convoy)
		and is_instance_valid(modes._ally)
		and modes._ally.team_id == player.team_id,
		"Convoy Ambush includes the allied combat bot requested by the player."
	)
	_check(
		modes._convoy.get_node("CombatAI").role == "convoy"
		and modes._spawned_tanks.size() == 5
		and is_instance_valid(modes._engineer)
		and modes._generator_visuals.size() == 2,
		"Reactor Breakout starts with convoy, ally, first ambush and two generators."
	)
	var convoy_start_z := modes._convoy.global_position.z
	await _wait(90)
	_check(modes._convoy.global_position.z < convoy_start_z - 0.20, "Mammoth reactor convoy advances toward extraction.")

	loadout.modification = 0
	loadout.select_weapon("railgun")
	var rail_m0_tint := weapon.profile.beam_tint
	loadout.modification = 1
	loadout._apply_loadout()
	await _wait(2)
	_check(
		weapon.profile.beam_tint.g > rail_m0_tint.g
		and weapon.profile.beam_texture_path.ends_with("railgun.png"),
		"Railgun M0 is medium blue and M1 uses the uploaded lighter three-strand texture."
	)
	weapon._spawn_beam(Vector3(0, 2, 0), Vector3(0, 2, -30))
	await process_frame
	var beams := arena.find_children("*", "RailgunBeam", true, false)
	_check(
		not beams.is_empty()
		and (beams[-1] as RailgunBeam)._core_sprites.size() == 4
		and (beams[-1] as RailgunBeam)._helix_mesh.mesh.get_surface_count() == 6,
		"Railgun beam renders blurred core planes plus three intersecting strands."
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
		print("MILESTONE 8 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		print("MILESTONE 8 TEST FAILED: %d / %d" % [_failures.size(), _checks])
		quit(1)
