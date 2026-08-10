extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arena := (load("res://scenes/test_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(35)
	var player := arena.get_node("Player") as TankController
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	courses.select_course(0)

	var radii: Dictionary = {}
	var reverse_speeds: Dictionary = {}
	for hull_name in ["wasp", "viking", "mammoth"]:
		hulls.modification = 0
		hulls.select_hull(hull_name)
		player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 20)))
		await _wait(15)
		Input.action_press(&"move_forward")
		Input.action_press(&"turn_left")
		await _wait(300)
		var yaw_radians := absf(player.last_yaw_speed)
		radii[hull_name] = (
			absf(player.last_forward_speed) / yaw_radians
			if yaw_radians > 0.01 else INF
		)
		Input.action_release(&"turn_left")
		Input.action_release(&"move_forward")

		player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 20)))
		await _wait(15)
		Input.action_press(&"move_backward")
		await _wait(90)
		reverse_speeds[hull_name] = absf(player.get_speed_kph())
		Input.action_release(&"move_backward")
		await _wait(10)

	print("M13 turn radii: Wasp %.2f m, Viking %.2f m, Mammoth %.2f m" % [
		float(radii["wasp"]), float(radii["viking"]), float(radii["mammoth"]),
	])
	print("M13 reverse after 1.5 s: Wasp %.1f, Viking %.1f, Mammoth %.1f km/h" % [
		float(reverse_speeds["wasp"]),
		float(reverse_speeds["viking"]),
		float(reverse_speeds["mammoth"]),
	])
	var passed := (
		float(radii["wasp"]) < float(radii["viking"])
		and float(radii["viking"]) < float(radii["mammoth"])
		and float(radii["viking"]) <= 6.5
		and float(reverse_speeds["wasp"]) >= 25.0
		and float(reverse_speeds["viking"]) >= 22.0
		and float(reverse_speeds["mammoth"]) >= 12.0
	)
	print("MILESTONE 13 HANDLING BENCHMARK %s" % ("PASSED" if passed else "FAILED"))
	quit(0 if passed else 1)


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame
