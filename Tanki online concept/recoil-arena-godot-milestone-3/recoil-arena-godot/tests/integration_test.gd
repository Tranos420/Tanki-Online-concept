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
	var graphics_panel := arena.get_node("HUD/GraphicsSettingsPanel") as PanelContainer
	var engine_audio := player.get_node("EngineAudio") as TankEngineAudio
	var loadout := player.get_node("Loadout") as TankLoadoutController
	var ambient_audio := arena.get_node("AmbientAudio") as AudioStreamPlayer
	var sun := arena.get_node("Sun") as DirectionalLight3D
	var environment := (arena.get_node("WorldEnvironment") as WorldEnvironment).environment
	var blob_shadow := player.get_node("BlobShadow") as TankBlobShadow
	var graphics_settings := root.get_node("GraphicsSettings")

	_check(visuals.loaded_successfully, "Real Viking and Smoky models must load.")
	_check(player.last_grounded, "Player tank must settle on the diagnostic floor.")
	_check(target.last_grounded, "Target tank must settle on the diagnostic floor.")
	_check(engine_audio.idle_player.stream != null, "Legacy tank idle audio must load.")
	_check(engine_audio.acceleration_player.stream != null, "Legacy acceleration audio must load.")
	_check(engine_audio.moving_player.stream != null, "Legacy moving engine loop must load.")
	_check(ambient_audio.stream != null, "Arena ambient audio must load.")
	engine_audio.acceleration_player.play()
	engine_audio._previous_throttle = 1.0
	player.last_throttle = 0.0
	engine_audio._physics_process(0.016)
	_check(
		not engine_audio.acceleration_player.playing,
		"Acceleration audio must stop as soon as throttle is released."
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
	_check(
		player.global_position.z < start_position.z - 1.0,
		"Forward input must move the tank along its visual forward axis."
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
		player.global_position.distance_to(combo_start_position) > 0.8
		and combo_start_forward.angle_to(-player.global_basis.z.normalized()) > 0.12,
		"Forward and turn inputs must work simultaneously."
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
	Input.action_press(&"camera_up")
	await _wait_physics_frames(20)
	Input.action_release(&"camera_up")
	_check(
		camera_rig.height > starting_camera_height + 0.25,
		"E must move the third-person camera upward."
	)
	Input.action_press(&"camera_down")
	await _wait_physics_frames(20)
	Input.action_release(&"camera_down")
	_check(
		camera_rig.height < starting_camera_height + 0.20,
		"Q must move the third-person camera downward."
	)

	var camera_position_before_turret := camera_rig.global_position

	Input.action_press(&"turret_left")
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

	player.global_position = Vector3(-8.0, 0.12, 3.5)
	player.global_rotation = Vector3.ZERO
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	await _wait_physics_frames(8)
	Input.action_press(&"move_forward")
	var launch_speed: float = 0.0
	var airborne_speed: float = INF
	for _frame in 160:
		await physics_frame
		var horizontal_speed := Vector2(player.linear_velocity.x, player.linear_velocity.z).length()
		if player.last_grounded:
			launch_speed = maxf(launch_speed, horizontal_speed)
		elif horizontal_speed > 0.5:
			airborne_speed = minf(airborne_speed, horizontal_speed)
	Input.action_release(&"move_forward")
	_check(
		player.global_position.z < -4.0 and player.global_position.y > 0.45,
		"The beveled tank collider and slope traction must climb the ramp."
	)
	_check(
		airborne_speed == INF or airborne_speed >= launch_speed * 0.72,
		"Leaving the ramp must preserve horizontal momentum instead of air-braking."
	)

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
	await _wait_physics_frames(100)
	Input.action_release(&"move_forward")
	_check(
		target.global_position.z < pushed_target_start - 0.18,
		"The player hull must physically push the lighter passive target tank."
	)

	player.request_reset()
	target.request_reset()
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
	_check(
		weapon.profile.recoil_impulse < weapon.profile.impact_impulse * 0.12,
		"Weapon recoil must be tuned independently and far below target impact force."
	)

	loadout.select_weapon("firebird")
	await _wait_physics_frames(3)
	_check(
		loadout.weapon_name == "firebird" and weapon.profile.reload_time <= 0.10,
		"Key 2 loadout must provide the continuous short-range Firebird M0 profile."
	)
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
		and weapon.profile.alternate_barrels,
		"Key 3 loadout must provide alternating Twins plasma projectiles."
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
