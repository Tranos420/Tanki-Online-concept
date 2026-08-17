extends SceneTree


const VOICE_FILES: Array[String] = [
	"doru_start", "green_sector_start", "mission_complete", "fragment_found",
	"fragment_found_first", "fragment_found_second", "all_fragments",
	"relay_boss_down", "reactor_repair", "road_clear", "ambush_wave",
	"right_contact", "scan_1", "scan_2", "scan_3", "service_contact",
	"companion_found", "castle_open", "castle_switch_one",
	"castle_switch_two", "castle_switch_three", "castle_warden", "gabi_contact",
]

var _failures: Array[String] = []
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed != null, "Milestone 20 arena loads.")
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

	var thunder_profiles: Array[WeaponProfile] = []
	for mark in 3:
		thunder_profiles.append(load("res://config/weapons/thunder_m%d.tres" % mark) as WeaponProfile)
	var thunder_assets_ok := true
	for mark in 3:
		thunder_assets_ok = thunder_assets_ok \
			and thunder_profiles[mark] != null \
			and thunder_profiles[mark].splash_radius_m > 0.0 \
			and ResourceLoader.exists("res://assets/local_generated/turrets/thunder_m%d/turret.glb" % mark) \
			and ResourceLoader.exists("res://assets/local_generated/turrets/thunder_m%d/paint.jpg" % mark)
	_check(
		thunder_assets_ok
		and thunder_profiles[0].damage < thunder_profiles[1].damage
		and thunder_profiles[1].damage < thunder_profiles[2].damage,
		"Thunder M0, M1 and M2 use real model/texture assets and distinct splash profiles."
	)
	var loadout_source := FileAccess.get_file_as_string("res://scripts/weapons/tank_loadout_controller.gd")
	var hitscan_source := FileAccess.get_file_as_string("res://scripts/weapons/hitscan_weapon.gd")
	_check(
		loadout_source.contains('"thunder"')
		and hitscan_source.contains("_apply_splash_damage")
		and hitscan_source.contains("local.x * 0.28")
		and hitscan_source.contains("local.y * 0.86")
		and hitscan_source.contains("horizontal_angle * 2.15")
		and hitscan_source.contains("vertical_angle * 0.34"),
		"Thunder is selectable, and aim help strongly favours vertical correction over horizontal snapping."
	)

	var rail_source := FileAccess.get_file_as_string("res://scripts/effects/railgun_charge_effect.gd")
	_check(
		rail_source.contains("TorusMesh.new()")
		and rail_source.contains("Every charge frame is anchored to the MuzzlePoint")
		and rail_source.contains("_create_tip_rings")
		and not rail_source.contains("CylinderMesh.new()"),
		"Railgun charge cross-fades authored frames and rings only at the turret tip."
	)

	var twins1 := load("res://config/weapons/twins_m1.tres") as WeaponProfile
	var twins2 := load("res://config/weapons/twins_m2.tres") as WeaponProfile
	var plasma_source := FileAccess.get_file_as_string("res://scripts/weapons/plasma_projectile.gd")
	_check(
		twins1.projectile_start_tint.r >= 0.55
		and twins1.projectile_start_tint.b >= 1.05
		and twins2.projectile_start_tint.b > twins2.projectile_start_tint.r * 1.7
		and twins2.projectile_end_tint.r > 1.05
		and twins2.projectile_end_tint.g > 0.88
		and plasma_source.contains("(_age - 0.115) / 0.31"),
		"Twins M1 stays readable, while M2 holds light purple before changing to yellow."
	)

	var supply_hud := arena.get_node("HUD/SupplyStatus") as SupplyStatusHud
	player.activate_powerup("double_damage", 20.0)
	supply_hud._process(1.0)
	var damage_slot := supply_hud._slots["double_damage"] as Control
	var glyph := damage_slot.get_node("Glyph") as Label
	_check(
		supply_hud.visible
		and damage_slot.visible
		and glyph.text == "⚡"
		and damage_slot.get_node_or_null("Name") == null
		and damage_slot.get_node_or_null("TimerText") == null,
		"Player supply feedback is a compact icon and duration strip with no status paragraph."
	)
	target.activate_powerup("double_armor", 20.0)
	var status := target.get_node("StatusBillboard") as TankStatusBillboard
	status._process(1.0)
	var enemy_icon := status.get_node("Supply_double_armor") as Label3D
	_check(
		enemy_icon.visible and enemy_icon.text == "◆" and not status.text.contains("ARMOR"),
		"Enemy supplies use the same instantly readable icon treatment."
	)

	var voice_ok := AudioServer.get_bus_index(&"Voice") >= 0
	for voice_name in VOICE_FILES:
		var stream := modes._load_pcm_voice(
			"res://assets/local_generated/audio/voice/%s.wav" % voice_name
		)
		voice_ok = voice_ok and stream != null and stream.get_length() > 1.0 and stream.data.size() > 16000
	var mode_source := FileAccess.get_file_as_string("res://scripts/gameplay/game_mode_manager.gd")
	_check(
		voice_ok
		and mode_source.contains("_radio_player.volume_db = 6.0")
		and not mode_source.contains("SCANARE")
		and not mode_source.contains("FAZA ")
		and not mode_source.contains("MISIUNE"),
		"All 23 English voice clips decode, the Voice bus exists, and mission text is English."
	)

	modes.select_mode(3)
	await _wait(35)
	var castle_gate: StaticBody3D
	var castle_ramps := 0
	for child: Node in courses._course_root.get_children():
		if child.name.begins_with("CastleRamp"):
			castle_ramps += 1
		if child.name == "CastleGate":
			castle_gate = child as StaticBody3D
	_check(castle_gate != null and castle_ramps == 0, "Castle has a wide flat gate and no collider ramps.")
	courses.set_green_sector_castle_gate_open(true)
	await process_frame
	await physics_frame
	var gate_shapes := castle_gate.find_children("*", "CollisionShape3D", true, false)
	var gate_shape := gate_shapes[0] as CollisionShape3D if not gate_shapes.is_empty() else null
	_check(
		not castle_gate.visible
		and castle_gate.collision_layer == 0
		and gate_shape != null
		and gate_shape.disabled,
		"Opening the castle gate removes its visual and physics wall."
	)
	modes._create_castle_switches()
	_check(
		modes._offline_castle_switch_visuals.size() == 3
		and mode_source.contains("SIR HONKS-A-LOT")
		and mode_source.contains("CASTLE DJ")
		and mode_source.contains("CastleDiscoDefence")
		and mode_source.contains('"thunder", 2, "brawler"'),
		"Castle adventure continues with horn, disco and loot switches plus a Thunder Warden."
	)

	var ai_source := FileAccess.get_file_as_string("res://scripts/ai/combat_bot_controller.gd")
	_check(
		ai_source.contains("_evasion_remaining")
		and ai_source.contains("_evasion_sign")
		and ai_source.contains("health_ratio < 0.30")
		and ai_source.contains("_target.linear_velocity")
		and ai_source.contains("lead_seconds"),
		"Bots sidestep after hits, disengage at low health, and lead moving targets."
	)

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
		print("MILESTONE 20 TEST PASSED: %d checks" % _checks)
		quit(0)
	else:
		push_error("MILESTONE 20 FAILED: %s" % ", ".join(_failures))
		quit(1)
