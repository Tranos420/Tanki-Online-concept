class_name TestCourseManager
extends Node3D


const COURSE_NAMES := [
	"PISTĂ DREAPTĂ / accelerație, frânare, împingere",
	"CIRCUIT / viraj, aderență, derapaj",
	"OBSTACOLE / rampe, trepte, denivelări",
	"ARENA FORTRESS / Deathmatch free-for-all",
	"REACTOR BREAKOUT / Convoy Ambush 2.0",
	"PARKOUR RIDGE / rampe late, poduri și aterizări",
]

const TEST_COURSE_ORDER := [0, 1, 2, 5]

@export var player_path: NodePath
@export var target_path: NodePath
@export_file("*.jpg", "*.png", "*.webp") var asphalt_texture_path: String
@export_file("*.jpg", "*.png", "*.webp") var concrete_texture_path: String
@export_file("*.jpg", "*.png", "*.webp") var steel_texture_path: String

var course_index: int = 0
var _player: TankController
var _target: TankController
var _course_root: Node3D
var _telemetry: Label
var _start_position: Vector3
var _asphalt: StandardMaterial3D
var _concrete: StandardMaterial3D
var _steel: StandardMaterial3D


func _ready() -> void:
	_player = get_node_or_null(player_path) as TankController
	_target = get_node_or_null(target_path) as TankController
	_asphalt = _make_material(asphalt_texture_path, 0.92, 0.0)
	_concrete = _make_material(concrete_texture_path, 0.88, 0.0)
	_steel = _make_material(steel_texture_path, 0.72, 0.18)
	_create_telemetry()
	select_course(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_test_map"):
		var modes := get_tree().get_first_node_in_group(&"game_mode_manager") as GameModeManager
		if modes != null and modes.mode_index != 0:
			return
		var current_test_index := TEST_COURSE_ORDER.find(course_index)
		select_course(TEST_COURSE_ORDER[(current_test_index + 1) % TEST_COURSE_ORDER.size()])


func _process(_delta: float) -> void:
	if _telemetry == null or _player == null:
		return
	var distance_travelled := Vector2(
		_player.global_position.x - _start_position.x,
		_player.global_position.z - _start_position.z
	).length()
	_telemetry.text = "%s\nM: schimbă harta   R: reset   %.1f km/h   %.0f m" % [
		COURSE_NAMES[course_index],
		absf(_player.get_speed_kph()),
		distance_travelled,
	]


func select_course(index: int) -> void:
	course_index = posmod(index, COURSE_NAMES.size())
	_clear_course()
	_course_root = Node3D.new()
	_course_root.name = "Course_%d" % course_index
	add_child(_course_root)
	match course_index:
		0:
			_build_straight_course()
		1:
			_build_circuit_course()
		2:
			_build_obstacle_course()
		3:
			_build_deathmatch_arena()
		4:
			_build_convoy_canyon()
		5:
			_build_parkour_ridge()
	_reset_tanks_for_course()


func _clear_course() -> void:
	for child: Node in get_children():
		if child is CanvasLayer:
			continue
		remove_child(child)
		child.queue_free()


func _build_straight_course() -> void:
	_add_box("Runway", Vector3(30.0, 0.8, 280.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	_add_box("LeftWall", Vector3(1.0, 1.5, 280.0), Vector3(-15.5, 0.55, 0), Vector3.ZERO, _steel)
	_add_box("RightWall", Vector3(1.0, 1.5, 280.0), Vector3(15.5, 0.55, 0), Vector3.ZERO, _steel)
	for z in range(-120, 121, 20):
		_add_visual_box(
			"Marker_%d" % z,
			Vector3(0.18, 0.025, 5.0),
			Vector3(0, 0.025, float(z)),
			_concrete
		)
	for lane_x in [-7.5, 7.5]:
		_add_visual_box("Lane", Vector3(0.12, 0.02, 270.0), Vector3(lane_x, 0.02, 0), _concrete)


func _build_circuit_course() -> void:
	_add_box("CircuitGround", Vector3(125.0, 0.8, 125.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	var segments := 40
	var track_radius := 42.0
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		var tangent_rotation := Vector3(0, -angle, 0)
		var radial := Vector3(sin(angle), 0, cos(angle))
		_add_box(
			"OuterWall_%02d" % i,
			Vector3(7.2, 1.25, 0.75),
			radial * 54.0 + Vector3.UP * 0.35,
			tangent_rotation,
			_steel
		)
		_add_box(
			"InnerWall_%02d" % i,
			Vector3(5.2, 1.25, 0.75),
			radial * 30.0 + Vector3.UP * 0.35,
			tangent_rotation,
			_concrete
		)
		_add_visual_box(
			"Guide_%02d" % i,
			Vector3(3.8, 0.025, 0.18),
			radial * track_radius + Vector3.UP * 0.025,
			_concrete,
			tangent_rotation
		)


func _build_obstacle_course() -> void:
	_add_box("ObstacleGround", Vector3(42.0, 0.8, 190.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	_add_box("LeftWall", Vector3(1.0, 1.4, 190.0), Vector3(-21.5, 0.5, 0), Vector3.ZERO, _steel)
	_add_box("RightWall", Vector3(1.0, 1.4, 190.0), Vector3(21.5, 0.5, 0), Vector3.ZERO, _steel)

	# Gentle and steep ramps compare traction and momentum conservation.
	_add_box("GentleRamp", Vector3(9.0, 0.55, 14.0), Vector3(-8.0, 1.0, 48.0), Vector3(deg_to_rad(10.0), 0, 0), _concrete)
	_add_box("SteepRamp", Vector3(9.0, 0.55, 12.0), Vector3(8.0, 1.25, 44.0), Vector3(deg_to_rad(16.0), 0, 0), _concrete)

	# Alternating slalom blocks reveal steering response and unwanted skating.
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		_add_box(
			"Slalom_%d" % i,
			Vector3(6.0, 2.1, 4.0),
			Vector3(side * 7.0, 1.05, 22.0 - i * 8.0),
			Vector3.ZERO,
			_steel
		)

	# Low repeated bumps test suspension without acting like brick walls.
	for i in 5:
		_add_box(
			"Bump_%d" % i,
			Vector3(32.0, 0.32, 1.5),
			Vector3(0, 0.12, -30.0 - i * 4.5),
			Vector3(deg_to_rad(-5.0 if i % 2 else 5.0), 0, 0),
			_concrete
		)

	# A narrow raised bridge checks collider width, balance and recovery.
	_add_box("BridgeRampUp", Vector3(7.5, 0.55, 10.0), Vector3(0, 0.85, -58.0), Vector3(deg_to_rad(-10.0), 0, 0), _concrete)
	_add_box("Bridge", Vector3(7.5, 1.0, 18.0), Vector3(0, 0.5, -70.0), Vector3.ZERO, _steel)


func _build_deathmatch_arena() -> void:
	_add_box("SteelworksGround", Vector3(112.0, 0.8, 112.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	_add_box("NorthWall", Vector3(112.0, 4.0, 1.2), Vector3(0, 1.6, -56), Vector3.ZERO, _steel)
	_add_box("SouthWall", Vector3(112.0, 4.0, 1.2), Vector3(0, 1.6, 56), Vector3.ZERO, _steel)
	_add_box("WestWall", Vector3(1.2, 4.0, 112.0), Vector3(-56, 1.6, 0), Vector3.ZERO, _steel)
	_add_box("EastWall", Vector3(1.2, 4.0, 112.0), Vector3(56, 1.6, 0), Vector3.ZERO, _steel)
	# Flat, readable combat space. The previous ramps ended against a solid core
	# and could not actually be climbed. Steelworks uses staggered low cover,
	# four open lanes and no decorative ramp that acts as a wall.
	_add_box("CentralCoverNorth", Vector3(16.0, 2.6, 4.0), Vector3(-10, 0.9, -8), Vector3.ZERO, _steel)
	_add_box("CentralCoverSouth", Vector3(16.0, 2.6, 4.0), Vector3(10, 0.9, 8), Vector3.ZERO, _steel)
	_add_box("CentralCoverWest", Vector3(4.0, 2.6, 14.0), Vector3(-8, 0.9, 10), Vector3.ZERO, _concrete)
	_add_box("CentralCoverEast", Vector3(4.0, 2.6, 14.0), Vector3(8, 0.9, -10), Vector3.ZERO, _concrete)
	for position_value in [
		Vector3(-30, 1.25, -27), Vector3(30, 1.25, -27),
		Vector3(-30, 1.25, 27), Vector3(30, 1.25, 27),
		Vector3(-42, 1.0, 0), Vector3(42, 1.0, 0),
		Vector3(0, 1.0, -42), Vector3(0, 1.0, 42),
	]:
		_add_box("SteelworksCover", Vector3(9.0, 2.5, 4.0), position_value, Vector3.ZERO, _concrete)
	# Thin diagonal blockers break Railgun sightlines without trapping hulls.
	_add_box("DiagonalCoverA", Vector3(13.0, 1.8, 2.5), Vector3(-21, 0.6, 16), Vector3(0, deg_to_rad(35.0), 0), _steel)
	_add_box("DiagonalCoverB", Vector3(13.0, 1.8, 2.5), Vector3(21, 0.6, -16), Vector3(0, deg_to_rad(35.0), 0), _steel)


func _build_convoy_canyon() -> void:
	_add_box("BreakoutRoad", Vector3(80.0, 0.8, 252.0), Vector3(0, -0.4, -2), Vector3.ZERO, _asphalt)
	_add_box("WestCliff", Vector3(7.0, 12.0, 252.0), Vector3(-43, 5.6, -2), Vector3.ZERO, _concrete)
	_add_box("EastCliff", Vector3(7.0, 12.0, 252.0), Vector3(43, 5.6, -2), Vector3.ZERO, _concrete)

	# The centre corridor is deliberately clear for the reactor. Ambush cover is
	# parked outside the 24 m convoy lane, so it creates combat pockets without
	# becoming an accidental navigation maze.
	for i in 4:
		var z := 88.0 - float(i) * 18.0
		var side := -1.0 if i % 2 == 0 else 1.0
		_add_box("AmbushBay_%d" % i, Vector3(9.0, 3.2, 6.0), Vector3(side * 30.0, 1.2, z), Vector3.ZERO, _steel)

	# Wide checkpoint gate; its barrier is the only object crossing the route.
	_add_box("SecurityGateLeft", Vector3(3.0, 7.0, 3.0), Vector3(-18, 3.1, 34), Vector3.ZERO, _steel)
	_add_box("SecurityGateRight", Vector3(3.0, 7.0, 3.0), Vector3(18, 3.1, 34), Vector3.ZERO, _steel)
	_add_box("SecurityGateTop", Vector3(39.0, 2.0, 3.0), Vector3(0, 7.0, 34), Vector3.ZERO, _steel)
	_add_box("SecurityGateBarrier", Vector3(33.0, 2.4, 1.0), Vector3(0, 1.2, 34), Vector3.ZERO, _steel)

	# Compact fork island leaves two genuinely wide, unobstructed routes.
	_add_box("RouteSplitter", Vector3(10.0, 4.0, 32.0), Vector3(0, 1.6, -18), Vector3.ZERO, _concrete)
	_add_box("ShortLaneCover", Vector3(6.0, 2.4, 5.0), Vector3(-31, 0.8, -35), Vector3.ZERO, _steel)
	_add_box("SafeLaneCoverA", Vector3(6.0, 2.2, 5.0), Vector3(31, 0.7, -6), Vector3.ZERO, _concrete)
	_add_box("SafeLaneCoverB", Vector3(6.0, 2.2, 5.0), Vector3(31, 0.7, -47), Vector3.ZERO, _concrete)

	# Final cover stays on the shoulders; the reactor can drive straight into the
	# extraction pocket even while allies and enemies are fighting.
	for x in [-29.0, 29.0]:
		_add_box("FinalCover", Vector3(8.0, 3.0, 6.0), Vector3(x, 1.1, -84), Vector3.ZERO, _steel)
	_add_box("ExtractionGateLeft", Vector3(3.0, 7.0, 3.0), Vector3(-11, 3.1, -121), Vector3.ZERO, _steel)
	_add_box("ExtractionGateRight", Vector3(3.0, 7.0, 3.0), Vector3(11, 3.1, -121), Vector3.ZERO, _steel)
	_add_box("ExtractionGateTop", Vector3(25.0, 2.5, 3.0), Vector3(0, 7.2, -121), Vector3.ZERO, _steel)


func _build_parkour_ridge() -> void:
	_add_box("ParkourGround", Vector3(70.0, 0.8, 320.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	_add_box("ParkourWestWall", Vector3(1.0, 2.0, 320.0), Vector3(-35.5, 0.6, 0), Vector3.ZERO, _steel)
	_add_box("ParkourEastWall", Vector3(1.0, 2.0, 320.0), Vector3(35.5, 0.6, 0), Vector3.ZERO, _steel)

	# 1. A real tabletop: wide overlapping transitions, visible deck and a clean
	# downhill. All three hulls can take it at full speed without catching a lip.
	_add_box("TableRampUp", Vector3(18.0, 0.55, 30.0), Vector3(0, 1.82, 94), Vector3(deg_to_rad(7.0), 0, 0), _concrete)
	_add_box("TableTop", Vector3(18.0, 0.65, 18.0), Vector3(0, 3.48, 70), Vector3.ZERO, _steel)
	_add_box("TableRampDown", Vector3(18.0, 0.55, 30.0), Vector3(0, 1.82, 46), Vector3(deg_to_rad(-7.0), 0, 0), _concrete)

	# 2. Broad left/right rollers create controlled suspension movement instead
	# of five random little boxes scattered around the lane.
	for index in 4:
		var side := -1.0 if index % 2 == 0 else 1.0
		_add_box(
			"ParkourWave_%d" % index,
			Vector3(18.0, 0.48, 16.0),
			Vector3(side * 9.0, 0.78, 15.0 - float(index) * 15.0),
			Vector3(deg_to_rad(5.5 if index % 2 == 0 else -5.5), 0, deg_to_rad(side * 2.5)),
			_concrete
		)

	# 3. Split challenge: a forgiving left approach and a faster, steeper right
	# approach merge onto one wide bridge. The deck is 12 m wide, not a balance
	# beam pretending to be a parkour map.
	_add_box("BridgeApproachEasy", Vector3(13.0, 0.55, 26.0), Vector3(-10, 1.30, -56), Vector3(deg_to_rad(6.0), 0, 0), _concrete)
	_add_box("BridgeApproachUp", Vector3(13.0, 0.55, 22.0), Vector3(10, 1.42, -57), Vector3(deg_to_rad(7.5), 0, 0), _concrete)
	_add_box("ParkourBridge", Vector3(24.0, 0.68, 34.0), Vector3(0, 1.90, -83), Vector3.ZERO, _steel)
	_add_box("BridgeApproachDown", Vector3(18.0, 0.55, 28.0), Vector3(0, 1.05, -113), Vector3(deg_to_rad(-4.5), 0, 0), _concrete)

	# 4. Finish chicane is readable from the bridge and has enough clearance for
	# Mammoth; it rewards steering without turning into a wall maze.
	_add_box("FinishChicaneLeft", Vector3(11.0, 2.6, 4.0), Vector3(-16, 1.0, -137), Vector3.ZERO, _steel)
	_add_box("FinishChicaneRight", Vector3(11.0, 2.6, 4.0), Vector3(16, 1.0, -149), Vector3.ZERO, _steel)
	_add_box("FinishGateLeft", Vector3(4.0, 3.0, 3.0), Vector3(-11, 1.1, -160), Vector3.ZERO, _steel)
	_add_box("FinishGateRight", Vector3(4.0, 3.0, 3.0), Vector3(11, 1.1, -160), Vector3.ZERO, _steel)


func set_convoy_gate_open(opened: bool) -> void:
	if _course_root == null:
		return
	for node: Node in _course_root.get_children():
		if not node.name.begins_with("SecurityGate"):
			continue
		var body := node as StaticBody3D
		body.visible = not opened
		body.collision_layer = 0 if opened else 1
		for shape_node: Node in body.find_children("*", "CollisionShape3D", true, false):
			(shape_node as CollisionShape3D).disabled = opened


func get_convoy_generator_positions() -> Array[Vector3]:
	return [Vector3(-23.0, 0.08, 43.0), Vector3(23.0, 0.08, 43.0)]


func _reset_tanks_for_course() -> void:
	var player_transform := Transform3D.IDENTITY
	var target_transform := Transform3D.IDENTITY
	match course_index:
		0:
			player_transform.origin = Vector3(0, 0.15, 118)
			target_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, -55))
		1:
			player_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.15, 42))
			target_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-14, 0.15, 42))
		2:
			player_transform.origin = Vector3(0, 0.15, 82)
			target_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, -84))
		3:
			player_transform.origin = Vector3(0, 0.15, 34)
			target_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, -34))
		4:
			player_transform.origin = Vector3(-5, 0.15, 108)
			target_transform.origin = Vector3(0, 0.15, 100)
		5:
			player_transform.origin = Vector3(0, 0.15, 125)
			target_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.15, -150))
	_start_position = player_transform.origin
	if _player != null:
		_player.set_world_spawn(player_transform)
	if _target != null:
		_target.set_world_spawn(target_transform)


func _add_box(
	label: String,
	size: Vector3,
	position: Vector3,
	rotation_value: Vector3,
	material: Material
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = position
	body.rotation = rotation_value
	body.collision_layer = 1
	body.collision_mask = 3
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	body.add_child(shape_node)
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_node.mesh = mesh
	body.add_child(mesh_node)
	_course_root.add_child(body)
	return body


func _add_visual_box(
	label: String,
	size: Vector3,
	position: Vector3,
	material: Material,
	rotation_value: Vector3 = Vector3.ZERO
) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = label
	mesh_node.position = position
	mesh_node.rotation = rotation_value
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_node.mesh = mesh
	_course_root.add_child(mesh_node)


func _make_material(path: String, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.roughness = roughness
	material.metallic = metallic
	if not path.is_empty() and ResourceLoader.exists(path):
		material.albedo_texture = load(path) as Texture2D
		material.uv1_scale = Vector3(8, 8, 8)
	return material


func _create_telemetry() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CourseTelemetry"
	layer.layer = 2
	add_child(layer)
	_telemetry = Label.new()
	_telemetry.name = "CourseLabel"
	_telemetry.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_telemetry.position = Vector2(-280, 16)
	_telemetry.size = Vector2(560, 54)
	_telemetry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telemetry.add_theme_font_size_override("font_size", 16)
	_telemetry.add_theme_color_override("font_color", Color(0.82, 1.0, 0.93))
	_telemetry.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.025, 0.95))
	_telemetry.add_theme_constant_override("outline_size", 5)
	layer.add_child(_telemetry)
