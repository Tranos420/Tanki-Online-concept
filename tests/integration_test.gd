extends SceneTree


var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed_scene := load("res://scenes/test_arena.tscn") as PackedScene
	_check(packed_scene != null, "The test arena scene must load.")
	if packed_scene == null:
		_finish()
		return

	var arena := packed_scene.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait_physics_frames(30)

	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var visuals := player.get_node("SuspensionRig/TankVisuals") as TankVisualAssembler
	var suspension := player.get_node("SuspensionRig") as TankSuspensionVisual
	var turret := player.get_node("SuspensionRig/TurretPivot") as TurretController
	var weapon := player.get_node("SuspensionRig/TurretPivot/Weapon") as HitscanWeapon
	var camera_rig := arena.get_node("CameraRig") as ThirdPersonCameraRig
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager
	var graphics_panel := arena.get_node("HUD/GraphicsSettingsPanel") as PanelContainer
	var engine_audio := player.get_node("EngineAudio") as TankEngineAudio
	var loadout := player.get_node("Loadout") as TankLoadoutController
	var hull_loadout := player.get_node("HullLoadout") as HullLoadoutController
	var reload_bar := arena.get_node("HUD/ReloadBar") as ReloadBar
	var ambient_audio := arena.get_node("AmbientAudio") as AudioStreamPlayer
	var sun := arena.get_node("Sun") as DirectionalLight3D
	var environment := (arena.get_node("WorldEnvironment") as WorldEnvironment).environment
	var blob_shadow := player.get_node("BlobShadow") as TankBlobShadow
	var turret_audio := turret.get_node("TurretRotationAudio") as AudioStreamPlayer3D
	var graphics_settings := root.get_node("GraphicsSettings")

	_check(courses != null, "The arena must provide the three-map test course manager.")
	_check(
		courses.COURSE_NAMES.size() >= 9
		and courses.get_node_or_null("Course_0/Runway") != null,
		"The default straight map must load for acceleration, braking and pushing tests."
	)
	courses.select_course(1)
	await _wait_physics_frames(3)
	_check(
		courses.get_node_or_null("Course_1/OuterWall_00") != null
		and courses.get_node_or_null("Course_1/InnerWall_00") != null,
		"The circular handling map must build inner and outer barriers."
	)
	courses.select_course(2)
	await _wait_physics_frames(3)
	_check(
		courses.get_node_or_null("Course_2/GentleRamp") != null
		and courses.get_node_or_null("Course_2/Slalom_0") != null
		and courses.get_node_or_null("Course_2/Bridge") != null,
		"The obstacle map must include ramps, slalom and a narrow bridge."
	)
	courses.select_course(0)
	await _wait_physics_frames(8)

	_check(visuals.loaded_successfully, "Real Viking and Smoky models must load.")
	_check(player.last_grounded, "Player tank must settle on the diagnostic floor.")
	_check(target.last_grounded, "Target tank must settle on the diagnostic floor.")
	_check(engine_audio.idle_player.stream != null, "Legacy tank idle audio must load.")
	_check(
		engine_audio.idle_player.playing and engine_audio.idle_volume_db >= 10.0,
		"The quiet legacy idle sample must be boosted enough to remain audible."
	)
	_check(engine_audio.acceleration_player.stream != null, "Legacy acceleration audio must load.")
	_check(engine_audio.moving_player.stream != null, "Legacy moving engine loop must load.")
	_check(ambient_audio.stream != null, "Arena ambient audio must load.")
	_check(turret_audio.stream != null, "The original turret rotation audio must load.")
	_check(reload_bar.weapon == weapon, "The bottom reload bar must follow the active weapon.")
	_check(
		reload_bar.get_node_or_null("Bar") != null
		and reload_bar.find_children("*", "Label", true, false).is_empty(),
		"Reload UI must contain only the green line, without a box or text."
	)
	_check(
		InputMap.has_action(&"cycle_weapon") and InputMap.has_action(&"cycle_hull"),
		"One key must cycle turrets and one key must cycle hulls."
	)
	engine_audio.acceleration_player.play()
	engine_audio._previous_throttle = 1.0
	player.last_throttle = 0.0
	engine_audio._physics_process(0.016)
	_check(
		engine_audio._acceleration_releasing
		and engine_audio.acceleration_player.playing
		and engine_audio.acceleration_player.volume_db < -6.0,
		"Acceleration audio must release smoothly instead of skipping or stopping abruptly."
	)

	Input.action_press(&"toggle_graphics")
	await process_frame
	Input.action_release(&"toggle_graphics")
	await process_frame
	_check(graphics_panel.visible, "F2 must open the clickable graphics settings panel.")
	var fog_button := graphics_panel.get_node("Columns/Right/Fog") as CheckBox
	fog_button.button_pressed = true
	await process_frame
	_check(
		environment.fog_enabled,
		"The Fog checkbox must change the active Environment resource."
	)
	fog_button.button_pressed = false

	var dynamic_shadows_button := graphics_panel.get_node(
		"Columns/Left/DynamicShadows"
	) as CheckBox
	dynamic_shadows_button.button_pressed = false
	await process_frame
	_check(not sun.shadow_enabled, "Dynamic shadows must toggle sun shadows.")
	dynamic_shadows_button.button_pressed = true

	var dynamic_lighting_button := graphics_panel.get_node(
		"Columns/Left/DynamicLighting"
	) as CheckBox
	dynamic_lighting_button.button_pressed = false
	await process_frame
	_check(not sun.visible, "Dynamic lighting must toggle the scene light.")
	dynamic_lighting_button.button_pressed = true

	var tank_shadow_button := graphics_panel.get_node(
		"Columns/Left/ShadowUnderTank"
	) as CheckBox
	tank_shadow_button.button_pressed = false
	await _wait_physics_frames(2)
	_check(not blob_shadow.visible, "Shadow under tank must toggle the blob shadow.")
	tank_shadow_button.button_pressed = true

	var soft_particles_button := graphics_panel.get_node(
		"Columns/Left/SoftParticles"
	) as CheckBox
	soft_particles_button.button_pressed = false
	await process_frame
	_check(
		not graphics_settings.is_enabled(&"soft_particles"),
		"Soft particles must update the live effect setting."
	)
	soft_particles_button.button_pressed = true

	var paint_blending_button := graphics_panel.get_node(
		"Columns/Right/AlternatePaintBlending"
	) as CheckBox
	paint_blending_button.button_pressed = true
	await process_frame
	_check(
		bool(visuals._tank_materials[0].get_shader_parameter(
			"alternate_paint_blending"
		)),
		"Alternate paint blending must update the tank shader."
	)
	paint_blending_button.button_pressed = false

	var deep_shadows_button := graphics_panel.get_node(
		"Columns/Right/DeepShadows"
	) as CheckBox
	deep_shadows_button.button_pressed = true
	await process_frame
	_check(sun.shadow_opacity > 0.95, "Deep shadows must increase shadow opacity.")
	deep_shadows_button.button_pressed = false

	var antialiasing_button := graphics_panel.get_node(
		"Columns/Right/Antialiasing"
	) as CheckBox
	antialiasing_button.button_pressed = false
	await process_frame
	_check(
		arena.get_viewport().msaa_3d == Viewport.MSAA_DISABLED,
		"Antialiasing must toggle viewport MSAA."
	)
	antialiasing_button.button_pressed = true

	var automatic_button := graphics_panel.get_node(
		"Columns/Left/AutomaticGraphicsQuality"
	) as CheckBox
	automatic_button.button_pressed = true
	await process_frame
	_check(
		graphics_settings.is_enabled(&"automatic_graphics_quality"),
		"Automatic graphics quality must enable the adaptive preset."
	)
	automatic_button.button_pressed = false
	graphics_panel.visible = false

	Input.action_press(&"toggle_debug")
	await process_frame
	Input.action_release(&"toggle_debug")
	await process_frame
	_check(
		(arena.get_node("HUD/DebugPanel") as Control).visible,
		"F3 action must toggle the diagnostic HUD."
	)

	var start_position := player.global_position
	Input.action_press(&"move_forward")
	await _wait_physics_frames(60)
	Input.action_release(&"move_forward")
	var speed_at_release := absf(player.last_forward_speed)
	await _wait_physics_frames(12)
	_check(
		player.global_position.z < start_position.z - 1.0,
		"Forward input must move the tank along its visual forward axis."
	)
	_check(
		absf(player.last_forward_speed) > speed_at_release * 0.55,
		"Releasing acceleration must decelerate progressively instead of stopping instantly."
	)
	await _wait_physics_frames(90)
	_check(
		absf(player.last_forward_speed) < speed_at_release * 0.35,
		"Coasting must settle in a controlled distance instead of sliding too long."
	)

	player.request_reset()
	await _wait_physics_frames(4)
	var start_forward := -player.global_basis.z.normalized()
	Input.action_press(&"turn_left")
	await _wait_physics_frames(35)
	Input.action_release(&"turn_left")
	var turned_forward := -player.global_basis.z.normalized()
	_check(
		start_forward.angle_to(turned_forward) > 0.15,
		"Left input must pivot the hull while stationary."
	)
	_check(
		start_forward.angle_to(turned_forward) < 1.15,
		"The tuned hull pivot must not snap around too quickly."
	)

	player.request_reset()
	await _wait_physics_frames(5)
	var combo_start_position := player.global_position
	var combo_start_forward := -player.global_basis.z.normalized()
	Input.action_press(&"move_forward")
	Input.action_press(&"turn_left")
	await _wait_physics_frames(40)
	Input.action_release(&"move_forward")
	Input.action_release(&"turn_left")
	_check(
		player.global_position.distance_to(combo_start_position) > 0.52
		and combo_start_forward.angle_to(-player.global_basis.z.normalized()) > 0.12,
		"Forward and turn inputs must work simultaneously."
	)
	_check(
		absf(player.linear_velocity.dot(player.global_basis.x)) > 0.02,
		"Steering under throttle must allow a small playable lateral drift."
	)

	player.request_reset()
	await _wait_physics_frames(5)
	var reverse_start_position := player.global_position
	var reverse_start_forward := -player.global_basis.z.normalized()
	Input.action_press(&"move_backward")
	Input.action_press(&"turn_right")
	await _wait_physics_frames(40)
	Input.action_release(&"move_backward")
	Input.action_release(&"turn_right")
	_check(
		player.global_position.z > reverse_start_position.z + 0.5
		and reverse_start_forward.angle_to(-player.global_basis.z.normalized()) > 0.10,
		"Reverse and turn inputs must work simultaneously."
	)

	player.request_reset()
	await _wait_physics_frames(5)
	var starting_camera_height := camera_rig.height
	var starting_camera_pitch := (-camera_rig.global_basis.z).y
	var starting_camera_distance := camera_rig.distance
	Input.action_press(&"camera_up")
	await _wait_physics_frames(40)
	Input.action_release(&"camera_up")
	_check(
		camera_rig.height > starting_camera_height + 1.0
		and camera_rig.distance > starting_camera_distance + 1.0,
		"E must move the camera both farther away and substantially upward."
	)
	var far_camera_pitch := (-camera_rig.global_basis.z).y
	_check(
		far_camera_pitch < starting_camera_pitch - 0.08,
		"Zooming out must create a steeper top-down view of the tank roof."
	)
	Input.action_press(&"camera_down")
	await _wait_physics_frames(40)
	Input.action_release(&"camera_down")
	_check(
		camera_rig.height < starting_camera_height + 0.20
		and camera_rig.distance < starting_camera_distance + 0.20,
		"Q must move the camera closer and lower, not only zoom the lens."
	)
	_check(
		(-camera_rig.global_basis.z).y > far_camera_pitch + 0.035,
		"Zooming in must return to a lower, more horizontal view."
	)
	_check(
		camera_rig._excluded_rids.size() >= 1,
		"Camera collision must exclude the player's own hull at maximum zoom-in."
	)

	var camera_position_before_turret := camera_rig.global_position

	Input.action_press(&"turret_left")
	await _wait_physics_frames(4)
	_check(
		turret_audio.playing and turret_audio.volume_db > -60.0,
		"Turret rotation audio must fade in while Z/X rotates the turret."
	)
	await _wait_physics_frames(30)
	Input.action_release(&"turret_left")
	_check(
		absf(turret.get_relative_angle_degrees()) > 20.0,
		"Turret input must rotate independently from the hull."
	)
	_check(
		Vector2(
			camera_rig.global_position.x,
			camera_rig.global_position.z
		).distance_to(Vector2(
			camera_position_before_turret.x,
			camera_position_before_turret.z
		)) > 0.5,
		"Rotating the turret must orbit the camera with the turret yaw."
	)

	Input.action_press(&"center_turret")
	await _wait_physics_frames(45)
	Input.action_release(&"center_turret")
	_check(
		absf(turret.get_relative_angle_degrees()) < 2.0,
		"Center turret input must return smoothly to zero."
	)

	var muzzle_flash := player.get_node(
		"SuspensionRig/TurretPivot/MuzzlePoint/MuzzleFlash"
	) as MuzzleFlash
	_check(
		muzzle_flash.vertical_ribbon.basis.x.normalized().dot(Vector3.FORWARD) > 0.98,
		"The Smoky muzzle ribbon must extend along the firing axis, not across it."
	)

	courses.select_course(2)
	await _wait_physics_frames(5)
	player.global_position = Vector3(-8.0, 0.15, 58.0)
	player.global_rotation = Vector3.ZERO
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	await _wait_physics_frames(8)
	Input.action_press(&"move_forward")
	var launch_speed: float = 0.0
	var airborne_speed: float = INF
	for _frame in 260:
		await physics_frame
		var horizontal_speed := Vector2(player.linear_velocity.x, player.linear_velocity.z).length()
		if player.last_grounded:
			launch_speed = maxf(launch_speed, horizontal_speed)
		elif launch_speed > 5.0 and player.global_position.y > 0.45 and airborne_speed == INF:
			airborne_speed = horizontal_speed
	Input.action_release(&"move_forward")
	_check(
		player.global_position.z < 48.0,
		"The beveled tank collider and tuned traction must climb the obstacle-course ramp."
	)
	_check(
		airborne_speed == INF or airborne_speed >= launch_speed * 0.72,
		"Leaving the ramp must preserve horizontal momentum instead of air-braking."
	)

	courses.select_course(0)
	await _wait_physics_frames(5)
	player.global_position = Vector3(0, 0.12, 3.0)
	player.global_rotation = Vector3.ZERO
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	target.global_position = Vector3(0, 0.12, -2.8)
	target.global_rotation = Vector3(0, PI, 0)
	target.linear_velocity = Vector3.ZERO
	target.angular_velocity = Vector3.ZERO
	await _wait_physics_frames(8)
	var pushed_target_start := target.global_position.z
	Input.action_press(&"move_forward")
	await _wait_physics_frames(150)
	var pushing_speed_kph := absf(player.get_speed_kph())
	Input.action_release(&"move_forward")
	_check(
		target.global_position.z < pushed_target_start - 0.50,
		"The player must keep applying drive force while physically pushing a tank."
	)
	_check(
		pushing_speed_kph >= 3.0 and pushing_speed_kph <= 8.0,
		"A Viking pushing another tank must slow from 47 km/h to roughly 5 km/h."
	)

	player.request_reset()
	target.request_reset()
	await _wait_physics_frames(5)
	player.global_position = Vector3(0, 0.15, 5.0)
	player.global_rotation = Vector3.ZERO
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	target.global_position = Vector3(0, 0.15, -8.0)
	target.global_rotation = Vector3(0, PI, 0)
	target.linear_velocity = Vector3.ZERO
	target.angular_velocity = Vector3.ZERO
	await _wait_physics_frames(5)
	turret.rotation.y = deg_to_rad(1.5)
	weapon.shot_audio.stop()
	weapon.shot_audio.stream = null
	weapon.profile = weapon.profile.duplicate()
	weapon.profile.shot_sound_path = ""
	weapon.profile.impact_sound_path = ""
	var target_speed_before := target.linear_velocity.length()
	var target_yaw_before := absf(target.angular_velocity.y)
	weapon.fire()
	await _wait_physics_frames(4)
	_check(weapon.shots_fired == 1, "Smoky must fire exactly one test shot.")
	_check(reload_bar.bar.value < 100.0, "Firing must visibly drain the reload bar.")
	_check(weapon.last_hit_name == "Target", "Smoky ray must hit the target tank.")
	_check(
		target.linear_velocity.length() > target_speed_before + 0.05,
		"Smoky impact must transfer momentum to the target at the hit point."
	)
	_check(
		absf(target.angular_velocity.y) > target_yaw_before + 0.01,
		"An off-center Smoky hit must rotate the target."
	)
	_check(
		absf(suspension.rotation.x) > 0.0002,
		"Firing must produce a visible suspension pitch response."
	)
	var impact_launch_speed := target.linear_velocity.slide(Vector3.UP).length()
	await _wait_physics_frames(55)
	_check(
		target.linear_velocity.slide(Vector3.UP).length() < impact_launch_speed * 0.35,
		"A passive tank must keep the hit impulse but quickly regain ground grip."
	)
	_check(
		weapon.profile.recoil_impulse >= 900.0
		and weapon.profile.recoil_impulse < weapon.profile.impact_impulse * 0.36,
		"Smoky recoil must be clearly felt by its own hull while remaining below target impact."
	)
	_check(
		weapon.profile.reload_time >= 1.5,
		"Smoky M0 reload must be slower than the previous 1.15 second tune."
	)
	var smoky_m0_flash_size := weapon.profile.muzzle_pixel_size
	loadout.modification = 1
	loadout._apply_loadout()
	await _wait_physics_frames(2)
	_check(
		weapon.profile.muzzle_pixel_size >= smoky_m0_flash_size * 1.20,
		"Smoky M1 shooting flash must be observably stronger than M0."
	)
	loadout.modification = 0

	loadout.select_weapon("firebird")
	await _wait_physics_frames(3)
	_check(
		loadout.weapon_name == "firebird" and weapon.profile.reload_time <= 0.10,
			"The turret cycle must provide the continuous short-range Firebird M0 profile."
	)
	_check(
		weapon.profile.continuous_fire
		and weapon.profile.magazine_capacity >= 30
		and weapon.profile.magazine_reload_time >= 3.5
		and weapon.profile.range_m <= 12.5
		and is_equal_approx(weapon.profile.spread_degrees, 30.0),
		"Firebird must be a short-range continuous 30 degree flame cone."
	)
	Input.action_press(&"fire")
	await _wait_physics_frames(3)
	_check(weapon.shot_audio.playing, "Firebird loop must play while Space is held.")
	_check(
		weapon._firebird_stream != null
		and weapon._firebird_stream._particles.size() > 0,
		"Firebird must emit large animated particles instead of a straight ribbon."
	)
	if weapon._firebird_stream != null and not weapon._firebird_stream._particles.is_empty():
		var flame_particle: Dictionary = weapon._firebird_stream._particles[0]
		_check(
			float(flame_particle["start_scale"]) < float(flame_particle["end_scale"]) * 0.30,
			"Firebird particles must begin small at the muzzle and expand after launch."
		)
	Input.action_release(&"fire")
	await _wait_physics_frames(2)
	_check(not weapon.shot_audio.playing, "Firebird loop must stop when Space is released.")
	var rounds_after_release := weapon.magazine_rounds
	_check(
		weapon.magazine_reload_remaining <= 0.0
		and rounds_after_release > 0
		and rounds_after_release < weapon.profile.magazine_capacity,
		"Releasing Firebird must preserve the partially used magazine instead of emptying it."
	)
	await _wait_physics_frames(24)
	_check(
		weapon.magazine_rounds > rounds_after_release,
		"Firebird energy must recharge progressively from its current level."
	)
	weapon.magazine_rounds = 1
	weapon.cooldown_remaining = 0.0
	Input.action_press(&"fire")
	await _wait_physics_frames(10)
	Input.action_release(&"fire")
	_check(
		weapon.magazine_rounds == 0
		and weapon.magazine_reload_remaining <= 0.0
		and not weapon.shot_audio.playing,
		"Firebird must stop cleanly when its finite energy reaches zero."
	)
	await _wait_physics_frames(24)
	_check(weapon.magazine_rounds > 0, "An empty Firebird magazine must regenerate gradually.")
	loadout.modification = 1
	loadout._apply_loadout()
	await _wait_physics_frames(3)
	_check(
		visuals.status.contains("Firebird M1"),
		"V must switch Firebird to its real M1 model and profile."
	)
	loadout.select_weapon("twins")
	await _wait_physics_frames(3)
	_check(
		weapon.profile.shot_kind == WeaponProfile.ShotKind.PROJECTILE
		and weapon.profile.alternate_barrels
		and weapon.profile.projectile_texture_path.ends_with("charge.png")
		and weapon.profile.projectile_frames == 10
		and weapon.profile.barrel_offset_m >= 0.60,
		"Twins must use the real ten-frame electric plasma animation from both barrels."
	)
	_check(
		weapon.profile.projectile_radius >= 1.20,
		"Twins plasma balls must be at least three times larger than the old tune."
	)
	loadout.modification = 1
	loadout._apply_loadout()
	await _wait_physics_frames(2)
	_check(
		weapon.profile.projectile_start_tint.b > weapon.profile.projectile_start_tint.r
		and weapon.profile.projectile_end_tint.r > weapon.profile.projectile_start_tint.r
		and weapon.profile.projectile_end_tint.b > weapon.profile.projectile_end_tint.r,
		"Twins M1 must launch blue and transition into a purple animated projectile."
	)
	weapon.cooldown_remaining = 0.0
	weapon.fire()
	await process_frame
	weapon.cooldown_remaining = 0.0
	weapon.fire()
	await process_frame
	var active_shot_voices := 0
	for child: Node in weapon.get_children():
		if child is AudioStreamPlayer3D and child != weapon.shot_audio:
			active_shot_voices += 1
	_check(
		active_shot_voices >= 2,
		"Rapid Twins shots must use overlapping audio voices without cutting each other."
	)

	loadout.modification = 0
	loadout.select_weapon("railgun")
	await _wait_physics_frames(3)
	_check(
		weapon.profile.requires_charge
		and is_equal_approx(weapon.profile.charge_time, 1.15)
		and weapon.profile.beam_tint.b > weapon.profile.beam_tint.g
		and weapon.profile.beam_tint.g > 0.65
		and visuals.status.contains("Railgun M0"),
		"Railgun M0 must use its light sky-blue textured beam and deliberate charge timing."
	)
	weapon._start_charge()
	await _wait_physics_frames(2)
	_check(
		is_instance_valid(weapon._railgun_charge_effect)
		and weapon._railgun_charge_effect._sprites.size() == 3,
		"Railgun charge must layer all three original charge textures before firing."
	)
	weapon._charging = false
	weapon._charge_remaining = 0.0
	weapon.cooldown_remaining = 0.0
	weapon.fire()
	await process_frame
	_check(
		not arena.find_children("*", "RailgunBeam", true, false).is_empty(),
		"Railgun must render its original beam texture when the shot releases."
	)
	loadout.modification = 1
	loadout._apply_loadout()
	await _wait_physics_frames(2)
	_check(
		visuals.status.contains("Railgun M1")
		and weapon.profile.beam_tint.g > 0.8,
		"Railgun M1 must switch to the visibly lighter blue beam."
	)

	hull_loadout.select_hull("wasp")
	await _wait_physics_frames(3)
	var light_mass := player.mass
	var light_recoil_response := player.handling.recoil_visual_response
	_check(
		hull_loadout.hull_name == "wasp" and visuals.status.contains("Wasp / Light"),
		"The hull cycle must use the real Wasp light hull."
	)
	_check(
		_count_hull_visuals(visuals) == 1,
		"Changing hull must remove the previous hull visual immediately."
	)
	hull_loadout.select_hull("mammoth")
	await _wait_physics_frames(3)
	_check(
		player.mass > light_mass * 2.0
		and player.handling.recoil_visual_response < light_recoil_response
		and visuals.status.contains("Mammoth / Heavy"),
		"The heavy hull must be heavier and react less to recoil than the light hull."
	)
	_check(
		player.handling.maximum_speed <= 7.6
		and player.handling.acceleration <= 3.15
		and player.handling.pivot_speed_degrees <= 44.0,
		"Mammoth must be substantially slower than the medium and light hulls."
	)
	_check(
		_count_hull_visuals(visuals) == 1,
		"Cycling through every hull must never stack old models on screen."
	)
	_check(
		player.handling.coast_deceleration < player.handling.braking,
		"Releasing acceleration must coast more gently than active braking."
	)

	for node: Node in arena.find_children("*", "AudioStreamPlayer3D", true, false):
		var audio_player := node as AudioStreamPlayer3D
		audio_player.stop()
		audio_player.stream = null
	ambient_audio.stop()
	ambient_audio.stream = null
	arena.queue_free()
	await process_frame
	await process_frame
	_finish()


func _wait_physics_frames(count: int) -> void:
	for _frame in count:
		await physics_frame


func _count_hull_visuals(visuals: TankVisualAssembler) -> int:
	var count := 0
	for child: Node in visuals.get_children():
		if child is Node3D:
			count += 1
	return count


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		_failures.append(message)
		push_error("FAIL: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("RECOIL ARENA INTEGRATION TEST PASSED")
		quit(0)
		return

	print("RECOIL ARENA INTEGRATION TEST FAILED: ", _failures.size(), " issue(s)")
	quit(1)
