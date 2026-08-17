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
	# Keep the real straight-lane navigation, but place the phase timer near its
	# threshold so CI does not need to wait the full five-minute mission.
	modes._generator_phase_elapsed = 74.0
	var reached_service_frame := -1
	var maximum_lane_offset := 0.0
	for frame in 2200:
		await physics_frame
		maximum_lane_offset = maxf(maximum_lane_offset, absf(modes._convoy.global_position.x))
		if modes._convoy_phase >= 1:
			reached_service_frame = frame
			break
	var service_z := modes._convoy.global_position.z
	# Advance the remaining authored timers deterministically. Navigation was
	# already exercised above; this validates the complete 310-second timeline.
	modes._process_convoy_breakout(60.1)
	modes._convoy.global_position.z = -84.0
	modes._process_convoy_breakout(100.1)
	modes._process_convoy_breakout(75.1)
	print("Convoy service frame=%d z=%.2f max_lane_offset=%.2f" % [
		reached_service_frame, service_z, maximum_lane_offset,
	])
	var passed := (
		reached_service_frame >= 0
		and reached_service_frame <= 2150
		and service_z <= 61.0
		and maximum_lane_offset < 7.0
		and modes._mission_finished
	)
	print("CONVOY PROGRESSION BENCHMARK %s" % ("PASSED" if passed else "FAILED"))
	quit(0 if passed else 1)


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame
