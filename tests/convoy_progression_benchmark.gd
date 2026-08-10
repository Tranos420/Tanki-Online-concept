extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arena := (load("res://scenes/test_arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(35)
	var modes := arena.get_node("GameModes") as GameModeManager
	modes.select_mode(2)
	await _wait(35)
	# The benchmark isolates navigation/progression. Combat remains active, but
	# the reactor receives enough temporary HP that the test measures routing.
	modes._convoy.current_health = 50000.0
	var reached_gate_frame := -1
	var opened_gate_frame := -1
	var resumed_route_frame := -1
	for frame in 2700:
		await physics_frame
		if modes._convoy_phase >= 1 and reached_gate_frame < 0:
			reached_gate_frame = frame
		if modes._convoy_phase >= 2 and opened_gate_frame < 0:
			opened_gate_frame = frame
		if modes._convoy_phase >= 3 and resumed_route_frame < 0:
			resumed_route_frame = frame
			break
	print("Convoy phase frames: gate=%d generators=%d route=%d" % [
		reached_gate_frame, opened_gate_frame, resumed_route_frame,
	])
	var passed := (
		reached_gate_frame >= 0
		and opened_gate_frame > reached_gate_frame
		and resumed_route_frame > opened_gate_frame
		and resumed_route_frame <= 2650
	)
	print("CONVOY PROGRESSION BENCHMARK %s" % ("PASSED" if passed else "FAILED"))
	quit(0 if passed else 1)


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame
