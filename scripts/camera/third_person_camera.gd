class_name ThirdPersonCameraRig
extends Node3D


@export var target_path: NodePath
@export var orientation_path: NodePath
@export_range(1.0, 30.0, 0.1) var distance: float = 8.2
@export_range(0.0, 10.0, 0.1) var height: float = 2.4
@export_range(3.0, 20.0, 0.1) var minimum_distance: float = 5.8
@export_range(3.0, 20.0, 0.1) var maximum_distance: float = 11.0
@export_range(0.1, 10.0, 0.1) var zoom_speed: float = 3.2
@export_range(0.0, 10.0, 0.1) var close_height: float = 2.7
@export_range(0.0, 10.0, 0.1) var far_height: float = 3.7
@export_range(-2.0, 2.0, 0.05) var close_look_offset: float = -0.35
@export_range(-2.0, 2.0, 0.05) var far_look_offset: float = 1.35
@export_range(0.1, 30.0, 0.1) var follow_sharpness: float = 9.0
@export_range(0.05, 2.0, 0.05) var collision_margin: float = 0.35

var _target: Node3D
var _orientation: Node3D
var _excluded_body: CollisionObject3D
var _target_distance: float


func _ready() -> void:
	_target = get_node_or_null(target_path) as Node3D
	_orientation = get_node_or_null(orientation_path) as Node3D
	if _target == null:
		push_error("ThirdPersonCameraRig target is missing.")
		set_physics_process(false)
		return

	if _orientation == null:
		_orientation = _target
	_excluded_body = _orientation as CollisionObject3D
	_target_distance = clampf(distance, minimum_distance, maximum_distance)
	set_as_top_level(true)
	global_position = _get_desired_position()
	look_at(_target.global_position, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	# Q moves closer/down; E moves farther/up, along the same diagonal orbit.
	var zoom_input := Input.get_axis(&"camera_down", &"camera_up")
	_target_distance = clampf(
		_target_distance + zoom_input * zoom_speed * delta,
		minimum_distance,
		maximum_distance
	)
	distance = move_toward(distance, _target_distance, zoom_speed * delta * 1.4)
	var zoom_ratio := inverse_lerp(minimum_distance, maximum_distance, distance)
	# The close view moves down but looks more steeply toward the hull. The far
	# view rises while flattening toward the horizon, matching Tanki's orbit.
	height = lerpf(close_height, far_height, zoom_ratio)

	var look_target := _get_look_target()
	var desired_position := _get_desired_position()
	desired_position = _resolve_camera_collision(look_target, desired_position)
	var follow_weight := 1.0 - exp(-follow_sharpness * delta)
	global_position = global_position.lerp(desired_position, follow_weight)
	look_at(look_target, Vector3.UP)


func _get_look_target() -> Vector3:
	var zoom_ratio := inverse_lerp(minimum_distance, maximum_distance, distance)
	return _target.global_position + Vector3.UP * lerpf(
		close_look_offset, far_look_offset, zoom_ratio
	)


func _get_desired_position() -> Vector3:
	var flat_back := _orientation.global_basis.z
	flat_back.y = 0.0
	if flat_back.length_squared() < 0.001:
		flat_back = Vector3.BACK
	else:
		flat_back = flat_back.normalized()
	return (
		_target.global_position
		+ flat_back * distance
		+ Vector3.UP * height
	)


func _resolve_camera_collision(from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if _excluded_body != null:
		query.exclude = [_excluded_body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	return hit["position"] + hit["normal"] * collision_margin
