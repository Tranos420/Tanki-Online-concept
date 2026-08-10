extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arena := (load("res://scenes/test_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(30)
	var player := arena.get_node("Player") as TankController
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager

	courses.select_course(0)
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 45)))
	await _wait(10)
	Input.action_press(&"move_forward")
	Input.action_press(&"turn_left")
	await _wait(300)
	var yaw_radians := absf(player.last_yaw_speed)
	var turn_radius := (
		absf(player.last_forward_speed) / yaw_radians if yaw_radians > 0.01 else INF
	)
	Input.action_release(&"turn_left")
	Input.action_release(&"move_forward")
	print(
		"Viking full-throttle circle: %.2f m radius at %.1f km/h, %.1f deg/s"
		% [turn_radius, absf(player.get_speed_kph()), absf(player.get_yaw_speed_degrees())]
	)

	courses.select_course(2)
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(-8, 0.15, 66)))
	await _wait(10)
	Input.action_press(&"move_forward")
	var launch_speed := 0.0
	var landing_speed := 0.0
	var saw_air := false
	var max_landing_kick := 0.0
	for _frame in 330:
		await physics_frame
		if not player.last_grounded:
			saw_air = true
			launch_speed = maxf(launch_speed, absf(player.last_forward_speed))
		elif saw_air and landing_speed <= 0.0:
			landing_speed = absf(player.last_forward_speed)
		max_landing_kick = maxf(max_landing_kick, player.last_landing_impact)
	Input.action_release(&"move_forward")
	var retention := landing_speed / maxf(launch_speed, 0.01)
	print(
		"Ramp landing: %.1f%% horizontal speed retained, landing rock %.2f m/s"
		% [retention * 100.0, max_landing_kick]
	)
	print(
		"MILESTONE 10 HANDLING BENCHMARK %s"
		% ("PASSED" if turn_radius <= 12.0 and retention >= 0.82 else "FAILED")
	)
	quit(0 if turn_radius <= 12.0 and retention >= 0.82 else 1)


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame
