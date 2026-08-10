extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arena := (load("res://scenes/test_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(20)
	var player := arena.get_node("Player") as TankController
	var target := arena.get_node("Target") as TankController
	var hulls := player.get_node("HullLoadout") as HullLoadoutController
	var courses := arena.get_node("ArenaGeometry") as TestCourseManager
	courses.select_course(0)
	target.global_position = Vector3(11, 0.15, -100)
	print("HULL BENCHMARK (flat runway)")
	for hull_name in ["wasp", "viking", "mammoth"]:
		hulls.select_hull(hull_name)
		player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 110)))
		await _wait(8)
		var target_speed := player.handling.maximum_speed * 0.90
		var elapsed := 0.0
		Input.action_press(&"move_forward")
		while elapsed < 8.0 and absf(player.last_forward_speed) < target_speed:
			await physics_frame
			elapsed += 1.0 / 60.0
		Input.action_release(&"move_forward")
		print("%s: 0-90%% %.2f s, speed %.1f / %.1f km/h" % [
			hull_name,
			elapsed,
			absf(player.get_speed_kph()),
			player.handling.maximum_speed * 3.6,
		])
		await _wait(10)

	# Contact benchmark for the requested Viking ~5 km/h push speed.
	hulls.select_hull("viking")
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 3.0)))
	target.set_world_spawn(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, -2.8)))
	await _wait(8)
	Input.action_press(&"move_forward")
	await _wait(150)
	Input.action_release(&"move_forward")
	print("Viking push speed: %.2f km/h" % absf(player.get_speed_kph()))

	for node: Node in arena.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node: Node in arena.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
	arena.queue_free()
	await process_frame
	quit(0)


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame
