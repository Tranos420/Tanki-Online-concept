class_name TeamObjectiveController
extends Node3D

const RuntimeAssets = preload("res://scripts/assets/runtime_asset_loader.gd")
const MAP_MATERIALS = preload("res://scripts/maps/map_materials.gd")
const CTF_ROOT := "res://assets/local_generated/modes/ctf/"
const CP_ROOT := "res://assets/local_generated/modes/cp/"

signal match_finished(winner_team: int, message: String)

var mode_id: String = ""
var target_score: int = 5
var team_one: Array[TankController] = []
var team_two: Array[TankController] = []
var team_one_score: float = 0.0
var team_two_score: float = 0.0
var _finished: bool = false
var _assignment_remaining: float = 0.0
var _score_tick: float = 0.0

var _flag_bases := {1: Vector3(0, 0.15, 92), 2: Vector3(0, 0.15, -92)}
var _flag_positions := {1: Vector3.ZERO, 2: Vector3.ZERO}
var _flag_carriers := {1: null, 2: null}
var _flag_at_base := {1: true, 2: true}
var _flag_visuals: Dictionary = {}
var _flag_stands: Dictionary = {}
var _flag_drop_lock_remaining := {1: 0.0, 2: 0.0}

var _control_positions: Array[Vector3] = [
	Vector3(-58, 0.08, 0), Vector3(0, 0.08, 0), Vector3(58, 0.08, 0),
]
var _control_progress: Array[float] = [0.0, 0.0, 0.0]
var _control_owners: Array[int] = [0, 0, 0]
var _control_visuals: Array[Node3D] = []
var _control_active_team: Array[int] = [0, 0, 0]
var _notification_audio: AudioStreamPlayer


func configure(
	new_mode_id: String,
	new_target_score: int,
	first_team: Array[TankController],
	second_team: Array[TankController]
) -> void:
	mode_id = new_mode_id
	target_score = maxi(new_target_score, 1)
	team_one = first_team
	team_two = second_team
	_notification_audio = AudioStreamPlayer.new()
	_notification_audio.name = "OriginalModeNotification"
	_notification_audio.bus = &"SFX"
	add_child(_notification_audio)
	if mode_id == "ctf":
		_build_flags()
	else:
		_build_control_points()
	_update_assignments()


func _physics_process(delta: float) -> void:
	if _finished:
		return
	for flag_team in [1, 2]:
		_flag_drop_lock_remaining[flag_team] = maxf(
			float(_flag_drop_lock_remaining[flag_team]) - delta,
			0.0
		)
	_assignment_remaining -= delta
	if _assignment_remaining <= 0.0:
		_assignment_remaining = 0.45
		_update_assignments()
	if mode_id == "ctf":
		_update_ctf()
	else:
		_update_control_points(delta)


func _unhandled_input(event: InputEvent) -> void:
	if mode_id != "ctf" or not event.is_action_pressed(&"drop_flag"):
		return
	var all_tanks: Array[TankController] = []
	all_tanks.append_array(team_one)
	all_tanks.append_array(team_two)
	for tank: TankController in all_tanks:
		if tank == null or not tank.player_control or not tank.is_alive:
			continue
		for flag_team in [1, 2]:
			if _flag_carriers[flag_team] == tank:
				var drop_position := tank.global_position + tank.global_basis.z * 4.6
				drop_position.y = 0.15
				_drop_flag(flag_team, drop_position, 0.85)
				get_viewport().set_input_as_handled()
				return


func notify_death(victim: TankController) -> void:
	if mode_id != "ctf":
		return
	for flag_team in [1, 2]:
		if _flag_carriers[flag_team] == victim:
			var dropped_position := victim.global_position
			dropped_position.y = 0.15
			_drop_flag(flag_team, dropped_position, 0.90)


func get_score_line() -> String:
	if mode_id == "ctf":
		return "BLUE %d — %d RED  •  FIRST TO %d FLAGS" % [
			roundi(team_one_score), roundi(team_two_score), target_score,
		]
	return "BLUE %d — %d RED  •  TARGET %d POINTS" % [
		roundi(team_one_score), roundi(team_two_score), target_score,
	]


func _build_flags() -> void:
	var stand_material := MAP_MATERIALS.textured(
		MAP_MATERIALS.CONCRETE_PATH, 0.90, 0.0, 3.0, Color(0.72, 0.75, 0.76)
	)
	for flag_team in [1, 2]:
		_flag_positions[flag_team] = _flag_bases[flag_team]
		var color := Color(0.16, 0.66, 1.0) if flag_team == 1 else Color(1.0, 0.20, 0.13)
		# Visual-only stand: no collision body can trap a tank or block pickup.
		var stand := Node3D.new()
		stand.name = "BlueFlagStand" if flag_team == 1 else "RedFlagStand"
		stand.position = _flag_bases[flag_team]
		var pedestal := CylinderMesh.new()
		pedestal.top_radius = 1.75
		pedestal.bottom_radius = 2.05
		pedestal.height = 0.20
		pedestal.radial_segments = 32
		pedestal.material = stand_material
		_add_mesh_instance(stand, "FlagPedestal", pedestal, Vector3.UP * 0.10)
		var stand_ring := TorusMesh.new()
		stand_ring.inner_radius = 1.75
		stand_ring.outer_radius = 2.15
		stand_ring.rings = 32
		stand_ring.ring_segments = 10
		stand_ring.material = _make_emissive_material(color, 0.85)
		_add_mesh_instance(stand, "FlagStandRing", stand_ring, Vector3.UP * 0.23)
		add_child(stand)
		_flag_stands[flag_team] = stand
		var root := Node3D.new()
		root.name = "BlueFlag" if flag_team == 1 else "RedFlag"
		var flag := Sprite3D.new()
		flag.name = "OriginalFlagSprite"
		flag.texture = RuntimeAssets.load_texture(
			CTF_ROOT + ("flag_blue.png" if flag_team == 1 else "flag_red.png")
		)
		flag.pixel_size = 0.018
		flag.position.y = 1.75
		flag.double_sided = true
		flag.shaded = true
		flag.transparent = true
		root.add_child(flag)
		var label := Label3D.new()
		label.text = "BLUE FLAG" if flag_team == 1 else "RED FLAG"
		label.position.y = 3.65
		label.font_size = 34
		label.outline_size = 8
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = color
		root.add_child(label)
		add_child(root)
		root.position = _flag_bases[flag_team]
		_flag_visuals[flag_team] = root


func _update_ctf() -> void:
	for flag_team in [1, 2]:
		var carrier := _flag_carriers[flag_team] as TankController
		if is_instance_valid(carrier) and carrier.is_alive:
			_flag_positions[flag_team] = carrier.global_position + Vector3.UP * 1.9
		elif carrier != null:
			_flag_carriers[flag_team] = null
		var visual := _flag_visuals[flag_team] as Node3D
		visual.global_position = _flag_positions[flag_team]
	var all_tanks: Array[TankController] = []
	all_tanks.append_array(team_one)
	all_tanks.append_array(team_two)
	for tank: TankController in all_tanks:
		if not is_instance_valid(tank) or not tank.is_alive or tank.spawn_protection_remaining > 0.0:
			continue
		var own_team := tank.team_id
		var enemy_team := 2 if own_team == 1 else 1
		if (
			_flag_carriers[enemy_team] == null
			and float(_flag_drop_lock_remaining[enemy_team]) <= 0.0
			and tank.global_position.distance_to(_flag_positions[enemy_team]) <= 3.8
		):
			_flag_carriers[enemy_team] = tank
			_flag_at_base[enemy_team] = false
			_play_original_sound(CTF_ROOT + "flag_taken.mp3")
		if (
			not _flag_at_base[own_team]
			and _flag_carriers[own_team] == null
			and tank.global_position.distance_to(_flag_positions[own_team]) <= 3.8
		):
			_reset_flag(own_team)
			_play_original_sound(CTF_ROOT + "flag_returned.mp3")
		if (
			_flag_carriers[enemy_team] == tank
			and _flag_at_base[own_team]
			and tank.global_position.distance_to(_flag_bases[own_team]) <= 5.2
		):
			if own_team == 1:
				team_one_score += 1.0
			else:
				team_two_score += 1.0
			_reset_flag(enemy_team)
			_play_original_sound(CTF_ROOT + "flag_captured.mp3")
			_check_finished()


func _reset_flag(flag_team: int) -> void:
	_flag_carriers[flag_team] = null
	_flag_positions[flag_team] = _flag_bases[flag_team]
	_flag_at_base[flag_team] = true
	_flag_drop_lock_remaining[flag_team] = 0.0


func _drop_flag(flag_team: int, position_value: Vector3, lock_seconds: float) -> void:
	_flag_carriers[flag_team] = null
	_flag_positions[flag_team] = position_value
	_flag_at_base[flag_team] = false
	_flag_drop_lock_remaining[flag_team] = maxf(lock_seconds, 0.0)
	_play_original_sound(CTF_ROOT + "flag_dropped.mp3")


func _build_control_points() -> void:
	var pedestal_material := MAP_MATERIALS.textured(
		MAP_MATERIALS.CONCRETE_PATH, 0.90, 0.0, 3.4, Color(0.68, 0.71, 0.72)
	)
	var trim_material := MAP_MATERIALS.textured(
		MAP_MATERIALS.METAL_PATH, 0.68, 0.24, 3.6, Color(0.78, 0.82, 0.80)
	)
	for point_index in _control_positions.size():
		var root := Node3D.new()
		root.name = "ControlPoint%s" % String.chr(65 + point_index)
		root.position = _control_positions[point_index]
		var pedestal := CylinderMesh.new()
		pedestal.top_radius = 2.15
		pedestal.bottom_radius = 2.45
		pedestal.height = 0.28
		pedestal.radial_segments = 32
		pedestal.material = pedestal_material
		_add_mesh_instance(root, "ConcretePedestal", pedestal, Vector3.UP * 0.14)
		var beacon_material := _make_emissive_material(Color(0.58, 0.64, 0.68), 0.65)
		var ring := TorusMesh.new()
		ring.inner_radius = 2.55
		ring.outer_radius = 3.08
		ring.rings = 48
		ring.ring_segments = 12
		ring.material = beacon_material
		_add_mesh_instance(root, "CaptureRing3D", ring, Vector3.UP * 0.32)
		var beacon := CylinderMesh.new()
		beacon.top_radius = 0.14
		beacon.bottom_radius = 0.22
		beacon.height = 2.15
		beacon.radial_segments = 20
		beacon.material = beacon_material
		_add_mesh_instance(root, "CaptureBeacon3D", beacon, Vector3.UP * 1.38)
		var cap := CylinderMesh.new()
		cap.top_radius = 0.52
		cap.bottom_radius = 0.52
		cap.height = 0.16
		cap.radial_segments = 20
		cap.material = trim_material
		_add_mesh_instance(root, "BeaconCap", cap, Vector3.UP * 2.48)
		root.set_meta("beacon_material", beacon_material)
		var label := Label3D.new()
		label.name = "Label"
		label.text = "POINT %s" % String.chr(65 + point_index)
		label.position.y = 3.20
		label.font_size = 42
		label.outline_size = 9
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(label)
		add_child(root)
		_control_visuals.append(root)


func _update_control_points(delta: float) -> void:
	for point_index in _control_positions.size():
		var blue := _count_team_in_radius(team_one, _control_positions[point_index], 8.2)
		var red := _count_team_in_radius(team_two, _control_positions[point_index], 8.2)
		var active_team := 1 if blue > red else (2 if red > blue else 0)
		var previous_active := _control_active_team[point_index]
		if active_team != previous_active:
			if previous_active != 0:
				_play_original_sound(CP_ROOT + (
					"ally_disrupted.mp3" if previous_active == 1 else "enemy_disrupted.mp3"
				))
			if active_team != 0:
				_play_original_sound(CP_ROOT + (
					"ally_connection.mp3" if active_team == 1 else "enemy_connection.mp3"
				))
			_control_active_team[point_index] = active_team
		var previous_owner := _control_owners[point_index]
		if blue != red:
			_control_progress[point_index] = clampf(
				_control_progress[point_index] + float(blue - red) * delta * 8.5,
				-100.0,
				100.0
			)
		if _control_progress[point_index] >= 100.0:
			_control_owners[point_index] = 1
		elif _control_progress[point_index] <= -100.0:
			_control_owners[point_index] = 2
		elif absf(_control_progress[point_index]) < 8.0:
			_control_owners[point_index] = 0
		if previous_owner != _control_owners[point_index]:
			var acting_team := active_team if active_team != 0 else previous_active
			if _control_owners[point_index] == 0:
				_play_original_sound(CP_ROOT + (
					"ally_neutralized.mp3" if acting_team == 1 else "enemy_neutralized.mp3"
				))
			else:
				_play_original_sound(CP_ROOT + (
					"ally_captured.mp3" if _control_owners[point_index] == 1 else "enemy_captured.mp3"
				))
		_update_control_visual(point_index)
	_score_tick += delta
	if _score_tick >= 1.0:
		_score_tick -= 1.0
		team_one_score += float(_control_owners.count(1))
		team_two_score += float(_control_owners.count(2))
		_check_finished()


func _count_team_in_radius(
	team: Array[TankController],
	position_value: Vector3,
	radius: float
) -> int:
	var count := 0
	for tank: TankController in team:
		if (
			is_instance_valid(tank)
			and tank.is_alive
			and tank.spawn_protection_remaining <= 0.0
			and tank.global_position.distance_to(position_value) <= radius
		):
			count += 1
	return count


func _update_control_visual(index: int) -> void:
	var root := _control_visuals[index]
	var ratio := clampf(absf(_control_progress[index]) / 100.0, 0.0, 1.0)
	var color := Color(0.62, 0.68, 0.70)
	if _control_progress[index] > 0.0:
		color = Color(0.16, 0.66, 1.0)
	elif _control_progress[index] < 0.0:
		color = Color(1.0, 0.20, 0.13)
	var beacon_material := root.get_meta("beacon_material", null) as StandardMaterial3D
	if beacon_material != null:
		beacon_material.albedo_color = color
		beacon_material.emission = color
		beacon_material.emission_energy_multiplier = 0.55 + ratio * 1.35
	var label := root.get_node("Label") as Label3D
	label.text = "POINT %s • %d%%" % [String.chr(65 + index), roundi(ratio * 100.0)]
	label.modulate = color


func _add_mesh_instance(
	parent: Node3D, label: String, mesh: Mesh, position_value: Vector3
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.position = position_value
	parent.add_child(instance)
	return instance


func _make_emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.34
	material.roughness = 0.46
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _update_assignments() -> void:
	if mode_id == "ctf":
		_assign_ctf_team(team_one, 1)
		_assign_ctf_team(team_two, 2)
	else:
		_assign_control_team(team_one, 1)
		_assign_control_team(team_two, 2)


func _assign_ctf_team(team: Array[TankController], team_id: int) -> void:
	var enemy_flag_team := 2 if team_id == 1 else 1
	var own_flag_team := team_id
	var friendly_carrier := _flag_carriers[enemy_flag_team] as TankController
	var enemy_carrier := _flag_carriers[own_flag_team] as TankController
	var available_bots: Array[TankController] = []
	for tank: TankController in team:
		var ai := tank.get_node_or_null("CombatAI") as CombatBotController if is_instance_valid(tank) else null
		if ai == null:
			continue
		if tank == friendly_carrier:
			var carrier_goal: Vector3 = (
				_flag_bases[team_id]
				if _flag_at_base[own_flag_team]
				else _get_safe_flag_hold_position(team_id, tank)
			)
			ai.set_objective_assignment("carrier", carrier_goal)
			continue
		available_bots.append(tank)

	var next_role := 0
	if not _flag_at_base[own_flag_team] and next_role < available_bots.size():
		# One dedicated returner either hunts the enemy carrier or drives to the
		# dropped friendly flag. The rest of the team keeps its own job.
		_set_ctf_role(
			available_bots[next_role],
			"return",
			enemy_carrier.global_position if is_instance_valid(enemy_carrier) else _flag_positions[own_flag_team],
			enemy_carrier
		)
		next_role += 1
	elif next_role < available_bots.size() and available_bots.size() >= 3:
		_set_ctf_role(available_bots[next_role], "defend", _flag_bases[team_id])
		next_role += 1

	if is_instance_valid(friendly_carrier):
		var desired_escorts := 2 if available_bots.size() >= 5 else 1
		var escort_count := mini(
			desired_escorts,
			maxi(available_bots.size() - next_role - 1, 0)
		)
		for _escort_index in escort_count:
			_set_ctf_role(
				available_bots[next_role],
				"escort_carrier",
				friendly_carrier.global_position,
				friendly_carrier
			)
			next_role += 1

	# At least one bot stays offensive. When a teammate already holds the flag,
	# attackers pressure the enemy base instead of forming a six-tank escort blob.
	while next_role < available_bots.size():
		_set_ctf_role(
			available_bots[next_role],
			"attack",
			_flag_bases[enemy_flag_team]
			if is_instance_valid(friendly_carrier)
			else _flag_positions[enemy_flag_team]
		)
		next_role += 1


func _set_ctf_role(
	tank: TankController,
	assignment: String,
	position_value: Vector3,
	follow: TankController = null
) -> void:
	var ai := tank.get_node_or_null("CombatAI") as CombatBotController
	if ai != null:
		ai.set_objective_assignment(assignment, position_value, follow)


func _get_safe_flag_hold_position(team_id: int, carrier: TankController) -> Vector3:
	var own_base: Vector3 = _flag_bases[team_id]
	var enemy_base: Vector3 = _flag_bases[2 if team_id == 1 else 1]
	var toward_centre := (enemy_base - own_base).normalized()
	var side := -1.0 if carrier.get_instance_id() % 2 == 0 else 1.0
	var lateral := Vector3(-toward_centre.z, 0.0, toward_centre.x)
	return own_base + toward_centre * 17.0 + lateral * side * 24.0


func _assign_control_team(team: Array[TankController], team_id: int) -> void:
	var bot_index := 0
	for tank: TankController in team:
		var ai := tank.get_node_or_null("CombatAI") as CombatBotController if is_instance_valid(tank) else null
		if ai == null:
			continue
		var preferred_index := bot_index % _control_positions.size()
		if _control_owners[preferred_index] == team_id:
			# One crew holds a captured point while others rotate toward uncaptured
			# objectives; roles can swap as ownership changes.
			ai.set_objective_assignment("defend", _control_positions[preferred_index])
		else:
			ai.set_objective_assignment("capture", _control_positions[preferred_index])
		bot_index += 1


func _check_finished() -> void:
	if team_one_score < target_score and team_two_score < target_score:
		return
	_finished = true
	var winner := 1 if team_one_score >= target_score else 2
	var label := "BLUE TEAM" if winner == 1 else "RED TEAM"
	match_finished.emit(winner, "%s WON %s" % [label, "CAPTURE THE FLAG" if mode_id == "ctf" else "CONTROL POINTS"])


func _play_original_sound(path: String) -> void:
	if _notification_audio == null:
		return
	var stream := RuntimeAssets.load_mp3(path)
	if stream == null:
		return
	_notification_audio.stream = stream
	_notification_audio.volume_db = -1.0
	_notification_audio.play()
