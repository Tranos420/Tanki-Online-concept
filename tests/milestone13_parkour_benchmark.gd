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
	courses.select_course(5)
	hulls.modification = 0
	hulls.select_hull("viking")
	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 118)))
	await _wait(20)

	var peak_height := player.global_position.y
	Input.action_press(&"move_forward")
	for _frame in 600:
		await physics_frame
		peak_height = maxf(peak_height, player.global_position.y)
	Input.action_release(&"move_forward")

	var progress := 118.0 - player.global_position.z
	print("M14 parkour tabletop: peak %.2f m, forward progress %.1f m" % [
		peak_height, progress,
	])
	var table_passed := peak_height >= 3.0 and progress >= 95.0

	player.set_world_spawn(Transform3D(Basis.IDENTITY, Vector3(-10, 0.15, -35)))
	await _wait(20)
	var bridge_peak := player.global_position.y
	Input.action_press(&"move_forward")
	for _frame in 600:
		await physics_frame
		bridge_peak = maxf(bridge_peak, player.global_position.y)
	Input.action_release(&"move_forward")
	var bridge_progress := -35.0 - player.global_position.z
	print("M14 parkour bridge: peak %.2f m, forward progress %.1f m" % [
		bridge_peak, bridge_progress,
	])
	var bridge_passed := bridge_peak >= 2.8 and bridge_progress >= 78.0
	var passed := table_passed and bridge_passed
	print("MILESTONE 14 PARKOUR BENCHMARK %s" % ("PASSED" if passed else "FAILED"))
	quit(0 if passed else 1)


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame
