class_name TestCourseManager
extends Node3D

const DestructibleMapProp = preload("res://scripts/maps/destructible_map_prop.gd")
const MAP_MATERIALS = preload("res://scripts/maps/map_materials.gd")


const COURSE_NAMES := [
	"STRAIGHT COURSE / acceleration, braking, pushing",
	"CIRCUIT / steering, grip, drifting",
	"OBSTACLES / ramps, steps, rough terrain",
	"ARENA FORTRESS / Deathmatch free-for-all",
	"REACTOR BREAKOUT / Convoy Ambush 2.0",
	"PARKOUR RIDGE / wide ramps, bridges and landings",
	"GREEN SECTOR / Lost Signal offline mission",
	"TWIN BRIDGES CITADEL / Capture the Flag",
	"TRIAD FOUNDRY / Control Points",
]

const TEST_COURSE_ORDER := [0, 1, 2, 5]
const COURSE_MAP_IDS := [
	"straight", "circuit", "obstacles", "steelworks", "reactor_canyon",
	"parkour_test", "green_sector", "twin_bridges", "triad_foundry",
]

@export var player_path: NodePath
@export var target_path: NodePath
@export_file("*.jpg", "*.png", "*.webp") var asphalt_texture_path := (
	"res://assets/local_generated/maps/test_arena/asphalt.jpg"
)
@export_file("*.jpg", "*.png", "*.webp") var concrete_texture_path := MAP_MATERIALS.CONCRETE_PATH
@export_file("*.jpg", "*.png", "*.webp") var steel_texture_path := MAP_MATERIALS.METAL_PATH

var course_index: int = 0
var _player: TankController
var _target: TankController
var _course_root: Node3D
var _telemetry: Label
var _start_position: Vector3
var _asphalt: StandardMaterial3D
var _concrete: StandardMaterial3D
var _steel: StandardMaterial3D
var _grass: StandardMaterial3D
var _grass_dark: StandardMaterial3D
var _dirt: StandardMaterial3D
var _bark: StandardMaterial3D
var _bark_dark: StandardMaterial3D
var _leaves: StandardMaterial3D
var _leaves_light: StandardMaterial3D
var _rock: StandardMaterial3D
var _moss: StandardMaterial3D
var _water: StandardMaterial3D
var _telemetry_refresh_remaining: float = 0.0


func _ready() -> void:
	_player = get_node_or_null(player_path) as TankController
	_target = get_node_or_null(target_path) as TankController
	_asphalt = _make_material(asphalt_texture_path, 0.92, 0.0)
	_concrete = _make_material(concrete_texture_path, 0.88, 0.0)
	_steel = _make_material(steel_texture_path, 0.72, 0.18)
	_grass = _make_noise_material(Color(0.20, 0.43, 0.18), 0.98, 1103, 0.045, 14.0)
	_grass_dark = _make_noise_material(Color(0.11, 0.29, 0.11), 0.98, 1201, 0.075, 10.0)
	_dirt = _make_noise_material(Color(0.46, 0.31, 0.17), 0.96, 2039, 0.065, 11.0)
	_bark = _make_noise_material(Color(0.48, 0.25, 0.10), 0.94, 3109, 0.18, 5.0)
	_bark_dark = _make_noise_material(Color(0.27, 0.12, 0.045), 0.96, 3203, 0.24, 6.0)
	_leaves = _make_noise_material(Color(0.12, 0.42, 0.15), 0.92, 4001, 0.12, 7.0)
	_leaves_light = _make_noise_material(Color(0.20, 0.56, 0.20), 0.90, 4201, 0.15, 8.0)
	_rock = _make_noise_material(Color(0.48, 0.52, 0.46), 0.92, 5101, 0.08, 9.0)
	_moss = _make_noise_material(Color(0.20, 0.38, 0.13), 0.98, 5209, 0.11, 8.0)
	_water = _make_color_material(Color(0.06, 0.24, 0.30, 0.82), 0.28)
	_create_telemetry()
	select_course(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_test_map"):
		var modes := get_tree().get_first_node_in_group(&"game_mode_manager") as GameModeManager
		if modes != null and modes.mode_index != 0:
			return
		var current_test_index := TEST_COURSE_ORDER.find(course_index)
		select_course(TEST_COURSE_ORDER[(current_test_index + 1) % TEST_COURSE_ORDER.size()])


func _process(delta: float) -> void:
	if _telemetry == null or _player == null:
		return
	_telemetry_refresh_remaining -= delta
	if _telemetry_refresh_remaining > 0.0:
		return
	_telemetry_refresh_remaining = 0.10
	var distance_travelled := Vector2(
		_player.global_position.x - _start_position.x,
		_player.global_position.z - _start_position.z
	).length()
	_telemetry.text = "%s\nM: change course   R: reset   %.1f km/h   %.0f m" % [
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
		6:
			_build_green_sector()
		7:
			_build_capture_the_flag_arena()
		8:
			_build_control_points_arena()
	_reset_tanks_for_course()


func get_current_map_id() -> String:
	return COURSE_MAP_IDS[course_index]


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
	for crate_position in [Vector3(-10, 1.2, 72), Vector3(10, 1.2, 6), Vector3(-10, 1.2, -72)]:
		_add_destructible_prop("RunwayPushCrate", Vector3(2.6, 2.4, 2.6), crate_position, _steel, 70.0, 50.0, true)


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
	for crate_position in [Vector3(42, 1.2, 0), Vector3(0, 1.2, -42), Vector3(-42, 1.2, 0)]:
		_add_destructible_prop("CircuitPushCrate", Vector3(2.5, 2.4, 2.5), crate_position, _steel, 70.0, 50.0, true)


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
	for crate_position in [Vector3(-16, 1.2, 66), Vector3(16, 1.2, 3), Vector3(-16, 1.2, -46)]:
		_add_destructible_prop("ObstaclePushCrate", Vector3(2.5, 2.4, 2.5), crate_position, _steel, 70.0, 50.0, true)


func _build_deathmatch_arena() -> void:
	# M23 Steelworks is 2.25x the old playable area. Ten tanks have independent
	# spawn pockets, multiple flanking loops and enough open space to keep the map
	# readable without restoring the unusable central ramp.
	_add_box("SteelworksGround", Vector3(168.0, 0.8, 168.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	_add_box("NorthWall", Vector3(168.0, 5.0, 1.6), Vector3(0, 2.0, -84), Vector3.ZERO, _steel)
	_add_box("SouthWall", Vector3(168.0, 5.0, 1.6), Vector3(0, 2.0, 84), Vector3.ZERO, _steel)
	_add_box("WestWall", Vector3(1.6, 5.0, 168.0), Vector3(-84, 2.0, 0), Vector3.ZERO, _steel)
	_add_box("EastWall", Vector3(1.6, 5.0, 168.0), Vector3(84, 2.0, 0), Vector3.ZERO, _steel)
	_add_visual_box("SteelworksServiceLaneX", Vector3(158.0, 0.035, 15.0), Vector3(0, 0.025, 0), _concrete)
	_add_visual_box("SteelworksServiceLaneZ", Vector3(15.0, 0.035, 158.0), Vector3(0, 0.025, 0), _concrete)
	for cover_data in [
		[Vector3(-18, 1.0, -13), Vector3(22.0, 2.8, 3.2), 14.0],
		[Vector3(18, 1.0, 13), Vector3(22.0, 2.8, 3.2), 14.0],
		[Vector3(-13, 1.0, 19), Vector3(3.2, 2.8, 20.0), 0.0],
		[Vector3(13, 1.0, -19), Vector3(3.2, 2.8, 20.0), 0.0],
		[Vector3(-48, 1.2, -37), Vector3(18.0, 3.2, 3.4), -22.0],
		[Vector3(48, 1.2, 37), Vector3(18.0, 3.2, 3.4), -22.0],
		[Vector3(47, 1.2, -42), Vector3(3.4, 3.2, 19.0), 12.0],
		[Vector3(-47, 1.2, 42), Vector3(3.4, 3.2, 19.0), 12.0],
		[Vector3(-68, 1.0, 8), Vector3(12.0, 2.8, 3.2), 0.0],
		[Vector3(68, 1.0, -8), Vector3(12.0, 2.8, 3.2), 0.0],
		[Vector3(8, 1.0, -68), Vector3(3.2, 2.8, 12.0), 0.0],
		[Vector3(-8, 1.0, 68), Vector3(3.2, 2.8, 12.0), 0.0],
	]:
		_add_box(
			"SteelworksLaneCover", cover_data[1], cover_data[0],
			Vector3(0, deg_to_rad(float(cover_data[2])), 0),
			_steel if absf(cover_data[0].x) < 30.0 else _concrete
		)
	# Compact procedural beacons define the four combat bays without stretching a
	# texture atlas over an unrelated wall mesh.
	for bay_position in [
		Vector3(-61, 0.08, -58), Vector3(61, 0.08, -58),
		Vector3(-61, 0.08, 58), Vector3(61, 0.08, 58),
	]:
		_add_signal_tower("SteelworksBayBeacon", bay_position, 5.4)
	for prop_data in [
		[Vector3(-33, 1.35, 51), Vector3(7.0, 2.7, 3.0), 105.0],
		[Vector3(33, 1.35, -51), Vector3(7.0, 2.7, 3.0), 105.0],
		[Vector3(-54, 1.55, 16), Vector3(3.2, 3.1, 9.0), 150.0],
		[Vector3(54, 1.55, -16), Vector3(3.2, 3.1, 9.0), 150.0],
	]:
		_add_destructible_prop("SteelworksBreakable", prop_data[1], prop_data[0], _steel, float(prop_data[2]), 145.0, false)
	for crate_position in [Vector3(-29, 1.2, -55), Vector3(29, 1.2, 55), Vector3(-58, 1.2, -20), Vector3(58, 1.2, 20)]:
		_add_destructible_prop("SteelworksCrate", Vector3(2.6, 2.4, 2.6), crate_position, _concrete, 72.0, 52.0, true)


func _build_convoy_canyon() -> void:
	_add_box("ConvoyRoad", Vector3(94.0, 0.8, 330.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	_add_box("WestBoundary", Vector3(5.0, 10.0, 330.0), Vector3(-49.5, 4.6, 0), Vector3.ZERO, _concrete)
	_add_box("EastBoundary", Vector3(5.0, 10.0, 330.0), Vector3(49.5, 4.6, 0), Vector3.ZERO, _concrete)

	# The complete 18 m centre lane is empty from spawn to extraction. All cover
	# stays on the shoulders so neither the reactor nor allied formation slots
	# can meet a wall, splitter or decorative prop on their authored route.
	for index in 7:
		var z := 112.0 - float(index) * 39.0
		var side := -1.0 if index % 2 == 0 else 1.0
		_add_box(
			"ShoulderCover_%02d" % index,
			Vector3(9.0, 2.6, 6.0),
			Vector3(side * 28.5, 0.9, z),
			Vector3.ZERO,
			_steel if index % 3 == 0 else _concrete
		)
	# Side combat pockets give the stronger M0–M2 patrols useful elevation and
	# flank routes while the reactor's authored 18 m centre lane stays clear.
	for index in 4:
		var z := 86.0 - float(index) * 70.0
		var side := -1.0 if index % 2 == 0 else 1.0
		_add_box(
			"AmbushRamp_%02d" % index,
			Vector3(12.0, 0.55, 18.0),
			Vector3(side * 35.0, 1.05, z),
			Vector3(deg_to_rad(7.0 if index % 2 == 0 else -7.0), 0, 0),
			_concrete
		)
		_add_box(
			"AmbushDeck_%02d" % index,
			Vector3(14.0, 1.2, 12.0),
			Vector3(side * 35.0, 0.6, z - 13.0),
			Vector3.ZERO,
			_steel
		)
	for z in [125.0, 18.0, -108.0]:
		_add_box("SignalPostL", Vector3(2.2, 7.0, 2.2), Vector3(-17, 3.1, z), Vector3.ZERO, _steel)
		_add_box("SignalPostR", Vector3(2.2, 7.0, 2.2), Vector3(17, 3.1, z), Vector3.ZERO, _steel)
		_add_visual_box("CheckpointBand", Vector3(30.0, 0.03, 1.2), Vector3(0, 0.03, z), _concrete)
	# Shoulder barricades make each wave a small arena. The centre 20 m corridor
	# remains collision-free for the reactor and its formation slots.
	for wall_data in [
		[Vector3(-34, 1.25, 126), Vector3(18.0, 3.1, 2.8), -12.0],
		[Vector3(34, 1.25, 104), Vector3(18.0, 3.1, 2.8), 12.0],
		[Vector3(-34, 1.25, 48), Vector3(3.0, 3.1, 22.0), 0.0],
		[Vector3(34, 1.25, 5), Vector3(3.0, 3.1, 22.0), 0.0],
		[Vector3(-34, 1.25, -58), Vector3(19.0, 3.1, 2.8), 14.0],
		[Vector3(34, 1.25, -116), Vector3(19.0, 3.1, 2.8), -14.0],
	]:
		_add_box(
			"ConvoyCombatWall",
			wall_data[1],
			wall_data[0],
			Vector3(0, deg_to_rad(float(wall_data[2])), 0),
			_steel
		)

	# Flat visual bands communicate the two mission stops without adding any
	# collision across the road.
	_add_visual_box("ServiceBand", Vector3(62.0, 0.025, 2.0), Vector3(0, 0.025, 54), _steel)
	_add_visual_box("ExtractionBand", Vector3(62.0, 0.025, 2.0), Vector3(0, 0.025, -86), _steel)
	_add_box("ExtractionPostLeft", Vector3(3.0, 7.0, 3.0), Vector3(-22, 3.1, -142), Vector3.ZERO, _steel)
	_add_box("ExtractionPostRight", Vector3(3.0, 7.0, 3.0), Vector3(22, 3.1, -142), Vector3.ZERO, _steel)
	for barrier_position in [Vector3(-33, 1.4, 70), Vector3(33, 1.4, 31), Vector3(-33, 1.4, -37), Vector3(33, 1.4, -91)]:
		_add_destructible_prop("ConvoyBreakable", Vector3(9.0, 2.8, 3.0), barrier_position, _steel, 120.0, 175.0, false)
	for crate_position in [Vector3(-38, 1.2, 112), Vector3(38, 1.2, 52), Vector3(-38, 1.2, -18), Vector3(38, 1.2, -126)]:
		_add_destructible_prop("ConvoyCrate", Vector3(2.8, 2.4, 2.8), crate_position, _concrete, 74.0, 56.0, true)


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
	# Side crates are optional physics toys and never occupy a ramp landing.
	for crate_position in [Vector3(-26, 1.2, 112), Vector3(26, 1.2, 30), Vector3(-27, 1.2, -36), Vector3(27, 1.2, -124)]:
		_add_destructible_prop("ParkourCrate", Vector3(2.8, 2.4, 2.8), crate_position, _steel, 72.0, 52.0, true)


func _build_green_sector() -> void:
	_add_box("ForestGround", Vector3(300.0, 0.8, 300.0), Vector3(0, -0.4, 0), Vector3.ZERO, _grass)
	_add_box("ForestNorth", Vector3(300.0, 7.0, 2.0), Vector3(0, 2.8, -150), Vector3.ZERO, _rock)
	_add_box("ForestSouth", Vector3(300.0, 7.0, 2.0), Vector3(0, 2.8, 150), Vector3.ZERO, _rock)
	_add_box("ForestWest", Vector3(2.0, 7.0, 300.0), Vector3(-150, 2.8, 0), Vector3.ZERO, _rock)
	_add_box("ForestEast", Vector3(2.0, 7.0, 300.0), Vector3(150, 2.8, 0), Vector3.ZERO, _rock)

	# Textured trails connect the three mission sectors and keep the larger map
	# readable from the low third-person camera.
	_add_visual_box("MainDirtTrail", Vector3(18.0, 0.04, 278.0), Vector3(0, 0.025, 0), _dirt)
	_add_visual_box("NorthWestTrail", Vector3(128.0, 0.045, 13.0), Vector3(-58, 0.030, 88), _dirt, Vector3(0, deg_to_rad(-8.0), 0))
	_add_visual_box("EastTrail", Vector3(118.0, 0.045, 12.0), Vector3(57, 0.030, 10), _dirt, Vector3(0, deg_to_rad(8.0), 0))
	_add_visual_box("SouthWestTrail", Vector3(92.0, 0.045, 12.0), Vector3(-42, 0.030, -91), _dirt, Vector3(0, deg_to_rad(-12.0), 0))
	_add_visual_box("MossClearingNorth", Vector3(46.0, 0.042, 38.0), Vector3(-105, 0.028, 88), _moss)
	_add_visual_box("MossClearingEast", Vector3(46.0, 0.042, 40.0), Vector3(103, 0.028, 5), _moss)
	_add_visual_box("MossClearingSouth", Vector3(52.0, 0.042, 42.0), Vector3(-57, 0.028, -96), _moss)

	# Landmarks: pond, abandoned camp, quarry ruins and the final relay complex.
	_add_visual_box("Pond", Vector3(42.0, 0.05, 29.0), Vector3(72, 0.035, 60), _water, Vector3(0, deg_to_rad(13.0), 0))
	_add_box("NorthCampWallA", Vector3(28.0, 2.8, 2.2), Vector3(-108, 1.0, 73), Vector3.ZERO, _concrete)
	_add_box("NorthCampWallB", Vector3(2.2, 2.8, 22.0), Vector3(-121, 1.0, 84), Vector3.ZERO, _concrete)
	_add_box("NorthCampCrateA", Vector3(4.5, 3.4, 4.5), Vector3(-98, 1.3, 83), Vector3.ZERO, _steel)
	_add_box("NorthCampCrateB", Vector3(5.0, 2.5, 5.0), Vector3(-113, 0.9, 98), Vector3(0, deg_to_rad(18.0), 0), _steel)
	_add_box("EastQuarryWallA", Vector3(25.0, 3.0, 2.4), Vector3(103, 1.1, -12), Vector3.ZERO, _rock)
	_add_box("EastQuarryWallB", Vector3(2.4, 3.0, 20.0), Vector3(115, 1.1, -2), Vector3.ZERO, _rock)
	_add_box("SouthBunkerA", Vector3(30.0, 3.8, 2.4), Vector3(-58, 1.5, -111), Vector3.ZERO, _concrete)
	_add_box("SouthBunkerB", Vector3(2.4, 3.8, 24.0), Vector3(-73, 1.5, -100), Vector3.ZERO, _concrete)
	_add_box("RelayWallLeft", Vector3(34.0, 4.2, 2.4), Vector3(-24, 1.7, -132), Vector3.ZERO, _concrete)
	_add_box("RelayWallRight", Vector3(34.0, 4.2, 2.4), Vector3(24, 1.7, -132), Vector3.ZERO, _concrete)
	_add_box("RelayTower", Vector3(5.0, 14.0, 5.0), Vector3(0, 6.6, -138), Vector3.ZERO, _steel)
	_build_green_sector_castle()
	_add_signal_tower("NorthCampAntenna", Vector3(-106, 0.08, 89), 8.0)
	_add_signal_tower("EastQuarryBeacon", Vector3(103, 0.08, 5), 5.8)
	_add_signal_tower("SouthBunkerBeacon", Vector3(-57, 0.08, -95), 5.8)
	for original_rock in [Vector3(-135, 0.08, 115), Vector3(135, 0.08, 101), Vector3(-132, 0.08, -126), Vector3(132, 0.08, -116)]:
		_add_rock_cluster(original_rock, 1.5)
	for barrier_position in [Vector3(-87, 1.4, 68), Vector3(83, 1.4, 30), Vector3(-33, 1.4, -91)]:
		_add_destructible_prop("ForestFallenBarrier", Vector3(9.0, 2.8, 3.0), barrier_position, _concrete, 112.0, 165.0, false)
	for crate_position in [Vector3(-96, 1.2, 99), Vector3(114, 1.2, 18), Vector3(-43, 1.2, -105), Vector3(29, 1.2, -121)]:
		_add_destructible_prop("ForestSupplyCrate", Vector3(2.8, 2.4, 2.8), crate_position, _steel, 74.0, 54.0, true)
	# Extra ruined walls turn the clearings into explorable combat spaces and
	# provide cover during the new triangulation scans.
	for wall_data in [
		[Vector3(-91, 1.1, 104), Vector3(18.0, 3.0, 2.2), 18.0],
		[Vector3(-126, 1.1, 57), Vector3(2.2, 3.0, 18.0), 0.0],
		[Vector3(86, 1.1, 25), Vector3(20.0, 3.0, 2.2), -16.0],
		[Vector3(126, 1.1, -30), Vector3(2.2, 3.0, 20.0), 0.0],
		[Vector3(-39, 1.1, -78), Vector3(18.0, 3.0, 2.2), 21.0],
		[Vector3(-87, 1.1, -121), Vector3(2.2, 3.0, 18.0), 0.0],
		[Vector3(18, 1.4, -112), Vector3(14.0, 3.6, 2.4), -12.0],
		[Vector3(-18, 1.4, -112), Vector3(14.0, 3.6, 2.4), 12.0],
	]:
		_add_box(
			"ForestRuinWall",
			wall_data[1],
			wall_data[0],
			Vector3(0, deg_to_rad(float(wall_data[2])), 0),
			_concrete if absf(wall_data[0].x) < 100.0 else _rock
		)
	for rock_position in [
		Vector3(-132, 0, 36), Vector3(-86, 0, 18), Vector3(126, 0, 67),
		Vector3(87, 0, -67), Vector3(34, 0, -103), Vector3(-118, 0, -57),
	]:
		_add_rock_cluster(rock_position, 0.85 + absf(rock_position.x) / 320.0)

	# Deterministic groves give the forest density without putting trunks on the
	# main path or directly over objectives.
	var random := RandomNumberGenerator.new()
	random.seed = 170817
	var protected_positions := [
		Vector3(0, 0, 132), Vector3(-108, 0, 90), Vector3(102, 0, 8),
		Vector3(-58, 0, -96), Vector3(0, 0, -132), Vector3(72, 0, 60),
	]
	var tree_count := 0
	var attempts := 0
	var tree_specs: Array[Dictionary] = []
	while tree_count < 62 and attempts < 700:
		attempts += 1
		var tree_position := Vector3(
			random.randf_range(-140.0, 140.0), 0.0,
			random.randf_range(-140.0, 140.0)
		)
		if absf(tree_position.x) < 14.0:
			continue
		# Keep the castle courtyard and its flat gate approach free of trunks.
		if tree_position.z < -66.0 and absf(tree_position.x) < 52.0:
			continue
		var is_protected := false
		for protected_position: Vector3 in protected_positions:
			if tree_position.distance_to(protected_position) < 17.0:
				is_protected = true
				break
		if is_protected:
			continue
		var tree_scale := random.randf_range(0.82, 1.24)
		_add_tree_collision("Pine_%02d" % tree_count, tree_position, tree_scale)
		tree_specs.append({"position": tree_position, "scale": tree_scale})
		tree_count += 1
	_add_forest_multimeshes(tree_specs)


func _build_green_sector_castle() -> void:
	# The north gate is a genuinely open, flat entrance. M19's decorative ramps
	# intersected the wall/battlement colliders and could trap every hull class.
	# M20 removes them completely and widens the drive-through lane to 34 metres.
	_add_box("CastleNorthWallWest", Vector3(27.0, 5.2, 3.0), Vector3(-30.5, 2.2, -72), Vector3.ZERO, _rock)
	_add_box("CastleNorthWallEast", Vector3(27.0, 5.2, 3.0), Vector3(30.5, 2.2, -72), Vector3.ZERO, _rock)
	_add_box("CastleWestWall", Vector3(3.0, 5.2, 72.0), Vector3(-44, 2.2, -107), Vector3.ZERO, _rock)
	_add_box("CastleEastWall", Vector3(3.0, 5.2, 72.0), Vector3(44, 2.2, -107), Vector3.ZERO, _rock)
	_add_box("CastleSouthWall", Vector3(88.0, 5.2, 3.0), Vector3(0, 2.2, -142), Vector3.ZERO, _rock)
	var tower_positions := [
		Vector3(-43, 4.3, -73), Vector3(43, 4.3, -73),
		Vector3(-43, 4.3, -141), Vector3(43, 4.3, -141),
	]
	for tower_index in tower_positions.size():
		_add_box(
			"CastleTower%d" % (tower_index + 1),
			Vector3(9.0, 9.4, 9.0),
			tower_positions[tower_index],
			Vector3.ZERO,
			_concrete
		)
	_add_box("CastleKeep", Vector3(30.0, 7.0, 11.0), Vector3(0, 3.0, -134), Vector3.ZERO, _concrete)
	_add_box("CastleGate", Vector3(30.0, 6.0, 2.4), Vector3(0, 2.6, -72), Vector3.ZERO, _steel)
	# Courtyard cover is deliberately low and offset from the centre lane. The
	# three control-switch areas remain reachable by Wasp, Viking and Mammoth.
	_add_box("CastleGuardBoothWest", Vector3(8.0, 3.2, 6.0), Vector3(-31, 1.25, -89), Vector3.ZERO, _concrete)
	_add_box("CastleGuardBoothEast", Vector3(8.0, 3.2, 6.0), Vector3(31, 1.25, -89), Vector3.ZERO, _concrete)
	_add_box("CastleBanquetTable", Vector3(13.0, 1.4, 3.0), Vector3(-20, 0.48, -118), Vector3(0, deg_to_rad(8.0), 0), _steel)
	_add_box("CastleSuspiciousCrates", Vector3(7.0, 2.7, 5.0), Vector3(22, 1.0, -121), Vector3(0, deg_to_rad(-11.0), 0), _steel)
	_add_castle_sign("ROYAL TAX OFFICE\nNO REFUNDS", Vector3(-28, 2.8, -132), Color(1.0, 0.76, 0.18))
	_add_castle_sign("GOOSE PARKING ONLY", Vector3(27, 2.6, -92), Color(0.42, 1.0, 0.66))


func _add_castle_sign(text_value: String, position_value: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.name = text_value.replace(" ", "").replace("\n", "")
	label.text = text_value
	label.position = position_value
	label.font_size = 44
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	_course_root.add_child(label)


func _build_capture_the_flag_arena() -> void:
	# The bases move apart and the side lanes widen, giving the 6v6 teams room to
	# escort a carrier. Bridges are completely flat drive-through decks, while a
	# wide collision-free floor marking is the only geometry under each flag.
	_add_box("CTFGround", Vector3(180.0, 0.8, 220.0), Vector3(0, -0.4, 0), Vector3.ZERO, _grass_dark)
	_add_box("CTFNorthWall", Vector3(180.0, 6.0, 2.0), Vector3(0, 2.5, -110), Vector3.ZERO, _rock)
	_add_box("CTFSouthWall", Vector3(180.0, 6.0, 2.0), Vector3(0, 2.5, 110), Vector3.ZERO, _rock)
	_add_box("CTFWestWall", Vector3(2.0, 6.0, 220.0), Vector3(-90, 2.5, 0), Vector3.ZERO, _rock)
	_add_box("CTFEastWall", Vector3(2.0, 6.0, 220.0), Vector3(90, 2.5, 0), Vector3.ZERO, _rock)
	_add_visual_box("CTFRiver", Vector3(180.0, 0.04, 28.0), Vector3(0, 0.03, 0), _water)
	for bridge_x in [-43.0, 0.0, 43.0]:
		_add_box("FlagBridgeFlat", Vector3(23.0, 0.32, 32.0), Vector3(bridge_x, 0.10, 0), Vector3.ZERO, _steel)
	for team_side: float in [-1.0, 1.0]:
		var base_z: float = team_side * 92.0
		_add_visual_box("FlagBaseClearZone", Vector3(48.0, 0.025, 22.0), Vector3(0, 0.02, base_z), _concrete)
		_add_visual_box("FlagApproachMarkerL", Vector3(0.30, 0.03, 28.0), Vector3(-13, 0.03, base_z - team_side * 13), _steel)
		_add_visual_box("FlagApproachMarkerR", Vector3(0.30, 0.03, 28.0), Vector3(13, 0.03, base_z - team_side * 13), _steel)
	for cover_data in [
		[Vector3(-69, 1.0, -51), Vector3(16, 2.8, 3)],
		[Vector3(69, 1.0, 51), Vector3(16, 2.8, 3)],
		[Vector3(-69, 1.0, 51), Vector3(3, 2.8, 18)],
		[Vector3(69, 1.0, -51), Vector3(3, 2.8, 18)],
		[Vector3(-21, 1.0, -49), Vector3(14, 2.8, 3)],
		[Vector3(21, 1.0, 49), Vector3(14, 2.8, 3)],
	]:
		_add_box("CTFFlankWall", cover_data[1], cover_data[0], Vector3.ZERO, _concrete)
	for rock_position in [Vector3(-79, 0.1, -24), Vector3(79, 0.1, 24), Vector3(-78, 0.1, 72), Vector3(78, 0.1, -72)]:
		_add_rock_cluster(rock_position, 1.35)
	for prop_data in [
		[Vector3(-53, 1.4, -24), Vector3(9.0, 2.8, 3.0)],
		[Vector3(53, 1.4, 24), Vector3(9.0, 2.8, 3.0)],
		[Vector3(-53, 1.4, 24), Vector3(3.0, 2.8, 9.0)],
		[Vector3(53, 1.4, -24), Vector3(3.0, 2.8, 9.0)],
	]:
		_add_destructible_prop("CTFBreakableBarricade", prop_data[1], prop_data[0], _concrete, 125.0, 170.0, false)
	for crate_position in [Vector3(-33, 1.2, -66), Vector3(33, 1.2, 66), Vector3(-72, 1.2, 18), Vector3(72, 1.2, -18)]:
		_add_destructible_prop("CTFPushableCrate", Vector3(2.8, 2.4, 2.8), crate_position, _steel, 78.0, 56.0, true)


func _build_control_points_arena() -> void:
	_add_box("FoundryGround", Vector3(220.0, 0.8, 160.0), Vector3(0, -0.4, 0), Vector3.ZERO, _asphalt)
	_add_box("FoundryNorth", Vector3(220.0, 6.0, 2.0), Vector3(0, 2.5, -80), Vector3.ZERO, _steel)
	_add_box("FoundrySouth", Vector3(220.0, 6.0, 2.0), Vector3(0, 2.5, 80), Vector3.ZERO, _steel)
	_add_box("FoundryWest", Vector3(2.0, 6.0, 160.0), Vector3(-110, 2.5, 0), Vector3.ZERO, _steel)
	_add_box("FoundryEast", Vector3(2.0, 6.0, 160.0), Vector3(110, 2.5, 0), Vector3.ZERO, _steel)
	_add_visual_box("FoundryMainConveyor", Vector3(208.0, 0.035, 12.0), Vector3(0, 0.025, 0), _concrete)
	for point_x in [-58.0, 0.0, 58.0]:
		_add_visual_box("PointFloor", Vector3(22.0, 0.04, 22.0), Vector3(point_x, 0.03, 0), _steel)
		_add_box("PointCoverNorth", Vector3(14.0, 2.8, 3.0), Vector3(point_x - 10, 1.0, -19), Vector3(0, deg_to_rad(12.0), 0), _concrete)
		_add_box("PointCoverSouth", Vector3(14.0, 2.8, 3.0), Vector3(point_x + 10, 1.0, 19), Vector3(0, deg_to_rad(12.0), 0), _concrete)
	for x in [-91.0, -31.0, 31.0, 91.0]:
		_add_box("FoundryColumn", Vector3(4.0, 6.5, 4.0), Vector3(x, 2.85, -48), Vector3.ZERO, _steel)
		_add_box("FoundryColumn", Vector3(4.0, 6.5, 4.0), Vector3(x, 2.85, 48), Vector3.ZERO, _steel)
	_add_signal_tower("FoundryAntennaNorth", Vector3(0, 0.08, -61), 7.0)
	_add_signal_tower("FoundryAntennaSouth", Vector3(0, 0.08, 61), 7.0)
	for prop_data in [
		[Vector3(-82, 1.5, -23), Vector3(10.0, 3.0, 3.0)],
		[Vector3(82, 1.5, 23), Vector3(10.0, 3.0, 3.0)],
		[Vector3(-27, 1.5, 43), Vector3(3.0, 3.0, 10.0)],
		[Vector3(27, 1.5, -43), Vector3(3.0, 3.0, 10.0)],
	]:
		_add_destructible_prop("FoundryBreakable", prop_data[1], prop_data[0], _steel, 138.0, 185.0, false)
	for crate_position in [Vector3(-96, 1.2, 12), Vector3(96, 1.2, -12), Vector3(-37, 1.2, -56), Vector3(37, 1.2, 56)]:
		_add_destructible_prop("FoundryCrate", Vector3(2.7, 2.4, 2.7), crate_position, _concrete, 76.0, 54.0, true)


func _add_signal_tower(label: String, position_value: Vector3, height: float) -> void:
	var root := Node3D.new()
	root.name = label
	root.position = position_value
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 1.55
	base_mesh.bottom_radius = 1.85
	base_mesh.height = 0.32
	base_mesh.radial_segments = 20
	base_mesh.material = _concrete
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = base_mesh
	base.position.y = 0.16
	root.add_child(base)
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.15
	mast_mesh.bottom_radius = 0.24
	mast_mesh.height = height
	mast_mesh.radial_segments = 12
	mast_mesh.material = _steel
	var mast := MeshInstance3D.new()
	mast.name = "Mast"
	mast.mesh = mast_mesh
	mast.position.y = height * 0.5 + 0.30
	root.add_child(mast)
	var crossbar_mesh := BoxMesh.new()
	crossbar_mesh.size = Vector3(2.8, 0.18, 0.18)
	crossbar_mesh.material = _steel
	var crossbar := MeshInstance3D.new()
	crossbar.name = "Crossbar"
	crossbar.mesh = crossbar_mesh
	crossbar.position.y = height * 0.78
	root.add_child(crossbar)
	_course_root.add_child(root)


func set_green_sector_castle_gate_open(opened: bool) -> void:
	if _course_root == null:
		return
	for node: Node in _course_root.get_children():
		if node.name != "CastleGate":
			continue
		var gate := node as StaticBody3D
		if gate == null:
			continue
		gate.visible = not opened
		gate.set_deferred("collision_layer", 0 if opened else 1)
		gate.set_deferred("collision_mask", 0 if opened else 3)
		for shape_node: Node in gate.find_children("*", "CollisionShape3D", true, false):
			(shape_node as CollisionShape3D).set_deferred("disabled", opened)


func _add_tree_collision(label: String, position_value: Vector3, scale_value: float) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = position_value
	body.collision_layer = 1
	body.collision_mask = 3
	var collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.72 * scale_value
	trunk_shape.height = 4.2 * scale_value
	collision.position.y = trunk_shape.height * 0.5
	collision.shape = trunk_shape
	body.add_child(collision)
	_course_root.add_child(body)


func _add_forest_multimeshes(tree_specs: Array[Dictionary]) -> void:
	if tree_specs.is_empty():
		return
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.48
	trunk_mesh.bottom_radius = 0.72
	trunk_mesh.height = 4.2
	trunk_mesh.radial_segments = 14
	trunk_mesh.material = _bark
	var trunk_multimesh := MultiMesh.new()
	trunk_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	trunk_multimesh.mesh = trunk_mesh
	trunk_multimesh.instance_count = tree_specs.size()
	var branch_segments: Array[Dictionary] = []
	for tree_index in tree_specs.size():
		var tree: Dictionary = tree_specs[tree_index]
		var tree_position: Vector3 = tree["position"]
		var tree_scale := float(tree["scale"])
		trunk_multimesh.set_instance_transform(
			tree_index,
			Transform3D(
				Basis.IDENTITY.scaled(Vector3.ONE * tree_scale),
				tree_position + Vector3.UP * 2.1 * tree_scale
			)
		)
		for root_index in 3:
			var root_angle := TAU * float(root_index) / 3.0 + float(tree_index % 11) * 0.03
			branch_segments.append({
				"start": tree_position + Vector3(0, 0.24, 0),
				"finish": tree_position + Vector3(cos(root_angle) * 1.6, 0.10, sin(root_angle) * 1.6) * tree_scale,
				"radius": 0.13 * tree_scale,
			})
		for branch_level in 4:
			var branch_y := (2.5 + float(branch_level) * 1.05) * tree_scale
			for side_index in 3:
				var branch_angle := TAU * float(side_index) / 3.0 + float(branch_level) * 0.72
				var branch_length := (2.25 - float(branch_level) * 0.28) * tree_scale
				branch_segments.append({
					"start": tree_position + Vector3(0, branch_y, 0),
					"finish": tree_position + Vector3(cos(branch_angle) * branch_length, branch_y + 0.24, sin(branch_angle) * branch_length),
					"radius": 0.095 * tree_scale,
				})
	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.name = "ForestTrunksBatch"
	trunk_instance.multimesh = trunk_multimesh
	_course_root.add_child(trunk_instance)
	_add_branch_multimesh(_course_root, branch_segments)
	for crown_index in 4:
		var crown_mesh := CylinderMesh.new()
		crown_mesh.top_radius = 0.12
		crown_mesh.bottom_radius = 3.75 - crown_index * 0.58
		crown_mesh.height = 3.7 - crown_index * 0.18
		crown_mesh.radial_segments = 16
		crown_mesh.material = _leaves_light if crown_index % 2 == 0 else _leaves
		var crown_multimesh := MultiMesh.new()
		crown_multimesh.transform_format = MultiMesh.TRANSFORM_3D
		crown_multimesh.mesh = crown_mesh
		crown_multimesh.instance_count = tree_specs.size()
		for tree_index in tree_specs.size():
			var tree: Dictionary = tree_specs[tree_index]
			var tree_position: Vector3 = tree["position"]
			var tree_scale := float(tree["scale"])
			var offset := Vector3(
				0.22 * sin(float(crown_index) * 2.1 + float(tree_index % 7)),
				(4.0 + crown_index * 1.55) * tree_scale,
				0.18 * cos(float(crown_index) * 1.7 + float(tree_index % 5))
			)
			var basis := Basis(Vector3.UP, float(crown_index) * 0.61)
			basis = basis.scaled(Vector3.ONE * tree_scale)
			crown_multimesh.set_instance_transform(
				tree_index, Transform3D(basis, tree_position + offset)
			)
		var crown_instance := MultiMeshInstance3D.new()
		crown_instance.name = "ForestCrownBatch%d" % crown_index
		crown_instance.multimesh = crown_multimesh
		_course_root.add_child(crown_instance)


func _add_branch_multimesh(parent: Node3D, segments: Array[Dictionary]) -> void:
	if segments.is_empty():
		return
	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = 0.72
	branch_mesh.bottom_radius = 1.0
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 6
	branch_mesh.material = _bark_dark
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = branch_mesh
	multimesh.instance_count = segments.size()
	for segment_index in segments.size():
		var segment: Dictionary = segments[segment_index]
		var start: Vector3 = segment["start"]
		var finish: Vector3 = segment["finish"]
		var direction := finish - start
		var radius := float(segment["radius"])
		var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
		basis = basis.scaled(Vector3(radius, direction.length(), radius))
		multimesh.set_instance_transform(
			segment_index,
			Transform3D(basis, (start + finish) * 0.5)
		)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	parent.add_child(instance)


func _add_rock_cluster(position_value: Vector3, scale_value: float) -> void:
	var body := StaticBody3D.new()
	body.name = "RockCluster"
	body.position = position_value
	body.collision_layer = 1
	body.collision_mask = 3
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6.0, 2.6, 5.0) * scale_value
	shape_node.position.y = 1.1 * scale_value
	shape_node.shape = shape
	body.add_child(shape_node)
	for rock_index in 4:
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = (1.7 + float(rock_index % 2) * 0.55) * scale_value
		rock_mesh.height = rock_mesh.radius * 2.0
		rock_mesh.radial_segments = 12
		rock_mesh.rings = 7
		rock_mesh.material = _moss if rock_index == 3 else _rock
		var rock := MeshInstance3D.new()
		rock.mesh = rock_mesh
		rock.position = Vector3(
			(float(rock_index % 2) * 2.5 - 1.25) * scale_value,
			(0.72 + float(rock_index % 3) * 0.22) * scale_value,
			(float(rock_index / 2) * 2.1 - 1.05) * scale_value
		)
		rock.scale = Vector3(1.0, 0.62 + float(rock_index % 2) * 0.16, 0.86)
		rock.rotation.y = float(rock_index) * 0.77
		body.add_child(rock)
	_course_root.add_child(body)


func get_spawn_points(map_id: String, team: int = 0) -> Array[Vector3]:
	# Every playable map owns grounded, obstacle-free spawn pockets. The game-mode
	# manager may raycast-adjust them, but it never needs to invent a coordinate or
	# keep a point after a failed ground query (the source of M22's void spawns).
	var team_one: Array[Vector3] = []
	var team_two: Array[Vector3] = []
	match map_id:
		"straight":
			team_one = [Vector3(0, 0.15, 118), Vector3(-7, 0.15, 98), Vector3(7, 0.15, 78)]
			team_two = [Vector3(0, 0.15, -118), Vector3(-7, 0.15, -98), Vector3(7, 0.15, -78)]
		"circuit":
			team_one = [Vector3(0, 0.15, 42), Vector3(14, 0.15, 39), Vector3(25, 0.15, 31)]
			team_two = [Vector3(0, 0.15, -42), Vector3(-14, 0.15, -39), Vector3(-25, 0.15, -31)]
		"obstacles":
			team_one = [Vector3(0, 0.15, 82), Vector3(-11, 0.15, 76), Vector3(11, 0.15, 76)]
			team_two = [Vector3(0, 0.15, -84), Vector3(-11, 0.15, -78), Vector3(11, 0.15, -78)]
		"parkour", "parkour_test":
			team_one = [
				Vector3(-24, 0.15, 142), Vector3(24, 0.15, 126),
				Vector3(-25, 0.15, 94), Vector3(25, 0.15, 63), Vector3(-25, 0.15, 25),
			]
			team_two = [
				Vector3(24, 0.15, -145), Vector3(-24, 0.15, -127),
				Vector3(25, 0.15, -94), Vector3(-25, 0.15, -54), Vector3(25, 0.15, -17),
			]
		"steelworks":
			team_one = [
				Vector3(-70, 0.15, -70), Vector3(-35, 0.15, -72),
				Vector3(0, 0.15, -72), Vector3(35, 0.15, -72), Vector3(70, 0.15, -70),
			]
			team_two = [
				Vector3(70, 0.15, 70), Vector3(35, 0.15, 72),
				Vector3(0, 0.15, 72), Vector3(-35, 0.15, 72), Vector3(-70, 0.15, 70),
			]
		"reactor_canyon":
			team_one = [Vector3(-8, 0.15, 145), Vector3(8, 0.15, 143), Vector3(-20, 0.15, 132), Vector3(20, 0.15, 132)]
			team_two = [Vector3(-29, 0.15, 104), Vector3(29, 0.15, 82), Vector3(-31, 0.15, 38), Vector3(31, 0.15, 3)]
		"green_sector":
			team_one = [
				Vector3(0, 0.15, 132), Vector3(-12, 0.15, 126), Vector3(12, 0.15, 126),
				Vector3(-24, 0.15, 112), Vector3(24, 0.15, 112),
			]
			team_two = [
				Vector3(-104, 0.15, 88), Vector3(-84, 0.15, 103), Vector3(-123, 0.15, 58),
				Vector3(101, 0.15, 7), Vector3(122, 0.15, -24), Vector3(84, 0.15, 30),
				Vector3(-58, 0.15, -94), Vector3(-82, 0.15, -118), Vector3(-29, 0.15, -80),
			]
		"twin_bridges":
			team_one = [
				Vector3(0, 0.15, 81), Vector3(-18, 0.15, 84), Vector3(18, 0.15, 84),
				Vector3(-40, 0.15, 96), Vector3(40, 0.15, 96), Vector3(0, 0.15, 101),
			]
			team_two = [
				Vector3(0, 0.15, -81), Vector3(18, 0.15, -84), Vector3(-18, 0.15, -84),
				Vector3(40, 0.15, -96), Vector3(-40, 0.15, -96), Vector3(0, 0.15, -101),
			]
		"triad_foundry":
			team_one = [
				Vector3(-96, 0.15, 0), Vector3(-94, 0.15, -25), Vector3(-94, 0.15, 25),
				Vector3(-88, 0.15, -53), Vector3(-88, 0.15, 53), Vector3(-72, 0.15, -64),
			]
			team_two = [
				Vector3(96, 0.15, 0), Vector3(94, 0.15, 25), Vector3(94, 0.15, -25),
				Vector3(88, 0.15, 53), Vector3(88, 0.15, -53), Vector3(72, 0.15, 64),
			]
		_:
			team_one = [Vector3(0, 0.15, 16)]
			team_two = [Vector3(0, 0.15, -16)]
	if team == 1:
		return team_one
	if team == 2:
		return team_two
	var combined: Array[Vector3] = team_one.duplicate()
	combined.append_array(team_two)
	return combined


func _reset_tanks_for_course() -> void:
	var map_id := get_current_map_id()
	var player_position := get_spawn_points(map_id, 1)[0]
	var target_position := get_spawn_points(map_id, 2)[0]
	var player_transform := Transform3D(_basis_toward_center(player_position), player_position)
	var target_transform := Transform3D(_basis_toward_center(target_position), target_position)
	_start_position = player_transform.origin
	if _player != null:
		_player.set_world_spawn(player_transform)
	if _target != null:
		_target.set_world_spawn(target_transform)


func _basis_toward_center(position_value: Vector3) -> Basis:
	var direction := Vector3(-position_value.x, 0.0, -position_value.z)
	if direction.length_squared() < 0.01:
		return Basis.IDENTITY
	direction = direction.normalized()
	return Basis(Vector3.UP, atan2(-direction.x, -direction.z))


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


func _add_destructible_prop(
	label: String,
	size: Vector3,
	position_value: Vector3,
	material: Material,
	health_value: float,
	mass_value: float,
	pushable: bool
) -> RigidBody3D:
	var prop := DestructibleMapProp.new() as RigidBody3D
	prop.name = "%s_%d" % [label, _course_root.get_child_count()]
	prop.position = position_value
	prop.linear_damp = 2.4 if pushable else 0.0
	prop.angular_damp = 3.2 if pushable else 0.0
	prop.call("configure", size, material, health_value, mass_value, pushable)
	_course_root.add_child(prop)
	return prop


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
	return MAP_MATERIALS.textured(path, roughness, metallic, 8.0)


func _make_color_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if color.a < 0.999:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _make_noise_material(
	color: Color,
	roughness: float,
	seed_value: int,
	frequency: float,
	uv_scale: float
) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.56
	var noise_texture := NoiseTexture2D.new()
	noise_texture.width = 256
	noise_texture.height = 256
	noise_texture.seamless = true
	noise_texture.normalize = true
	noise_texture.generate_mipmaps = true
	noise_texture.noise = noise
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = noise_texture
	material.uv1_scale = Vector3.ONE * uv_scale
	material.roughness = roughness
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
