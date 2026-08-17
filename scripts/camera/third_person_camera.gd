class_name ThirdPersonCameraRig
extends Node3D


@export var target_path: NodePath
@export var orientation_path: NodePath
@export_range(1.0, 30.0, 0.1) var distance: float = 8.0
@export_range(0.0, 16.0, 0.1) var height: float = 4.4
@export_range(3.0, 20.0, 0.1) var minimum_distance: float = 5.4
@export_range(3.0, 24.0, 0.1) var maximum_distance: float = 12.5
@export_range(0.1, 10.0, 0.1) var zoom_speed: float = 4.2
@export_range(0.0, 16.0, 0.1) var close_height: float = 1.65
@export_range(0.0, 16.0, 0.1) var far_height: float = 9.0
@export_range(-2.0, 3.0, 0.05) var look_height: float = 1.15
@export_range(0.1, 30.0, 0.1) var follow_sharpness: float = 9.0
@export_range(0.05, 2.0, 0.05) var collision_margin: float = 0.35

var _target: Node3D
var _orientation: Node3D
var _excluded_rids: Array[RID] = []
var _target_distance: float
var _respawn_transition_duration: float = 0.0
var _respawn_transition_remaining: float = 0.0
var _respawn_transition_start: Vector3 = Vector3.ZERO
var _respawn_transition_start_look: Vector3 = Vector3.ZERO
var _respawn_transition_target: Vector3 = Vector3.ZERO
var _respawn_transition_target_look: Vector3 = Vector3.ZERO
var _current_look_target: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"player_camera_rig")
	_target = get_node_or_null(target_path) as Node3D
	_orientation = get_node_or_null(orientation_path) as Node3D
	if _target == null:
		push_error("ThirdPersonCameraRig target is missing.")
		set_physics_process(false)
		return

	if _orientation == null:
		_orientation = _target
	_collect_excluded_bodies(_target)
	_collect_excluded_bodies(_orientation)
	_target_distance = clampf(distance, minimum_distance, maximum_distance)
	set_as_top_level(true)
	global_position = _get_desired_position()
	_current_look_target = _get_look_target()
	look_at(_current_look_target, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	# Q moves closer and physically lowers the camera. E moves farther and
	# raises it onto a much steeper orbit, revealing the roof and terrain.
	var zoom_input := Input.get_axis(&"camera_down", &"camera_up")
	_target_distance = clampf(
		_target_distance + zoom_input * zoom_speed * delta,
		minimum_distance,
		maximum_distance
	)
	distance = move_toward(distance, _target_distance, zoom_speed * delta * 1.4)
	var zoom_ratio := inverse_lerp(minimum_distance, maximum_distance, distance)
	height = lerpf(close_height, far_height, zoom_ratio)

	var look_target := _get_look_target()
	var desired_position := _get_desired_position()
	desired_position = _resolve_camera_collision(look_target, desired_position)
	if _respawn_transition_remaining > 0.0:
		_respawn_transition_remaining = maxf(_respawn_transition_remaining - delta, 0.0)
		var transition_ratio := 1.0 - (
			_respawn_transition_remaining / maxf(_respawn_transition_duration, 0.001)
		)
		var eased_ratio := transition_ratio * transition_ratio * (3.0 - 2.0 * transition_ratio)
		global_position = _respawn_transition_start.lerp(
			_respawn_transition_target, eased_ratio
		)
		_current_look_target = _respawn_transition_start_look.lerp(
			_respawn_transition_target_look, eased_ratio
		)
	else:
		var follow_weight := 1.0 - exp(-follow_sharpness * delta)
		global_position = global_position.lerp(desired_position, follow_weight)
		_current_look_target = _current_look_target.lerp(look_target, follow_weight)
	if global_position.distance_squared_to(_current_look_target) > 0.001:
		look_at(_current_look_target, Vector3.UP)


func begin_respawn_transition(duration_seconds: float = 1.35) -> void:
	if _target == null:
		return
	begin_respawn_transition_to(_target.global_transform, duration_seconds)


func begin_respawn_transition_to(
	spawn_transform: Transform3D,
	duration_seconds: float = 1.35
) -> void:
	_respawn_transition_start = global_position
	_respawn_transition_start_look = _current_look_target
	_respawn_transition_duration = maxf(duration_seconds, 0.1)
	_respawn_transition_remaining = _respawn_transition_duration
	var flat_back := spawn_transform.basis.z
	flat_back.y = 0.0
	flat_back = flat_back.normalized() if flat_back.length_squared() > 0.001 else Vector3.BACK
	_respawn_transition_target_look = spawn_transform.origin + Vector3.UP * look_height
	_respawn_transition_target = (
		spawn_transform.origin
		+ flat_back * distance
		+ Vector3.UP * height
	)
	_respawn_transition_target = _resolve_camera_collision(
		_respawn_transition_target_look,
		_respawn_transition_target
	)


func _get_look_target() -> Vector3:
	return _target.global_position + Vector3.UP * look_height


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
	query.exclude = _excluded_rids
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	return hit["position"] + hit["normal"] * collision_margin


func _collect_excluded_bodies(node: Node) -> void:
	var current := node
	while current != null:
		if current is CollisionObject3D:
			var rid := (current as CollisionObject3D).get_rid()
			if rid not in _excluded_rids:
				_excluded_rids.append(rid)
		current = current.get_parent()


func get_zoom_ratio() -> float:
	return inverse_lerp(minimum_distance, maximum_distance, distance)
