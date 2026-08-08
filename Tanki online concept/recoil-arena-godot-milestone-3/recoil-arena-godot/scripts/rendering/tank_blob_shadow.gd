class_name TankBlobShadow
extends MeshInstance3D


@export var target_path: NodePath = NodePath("..")
@export_range(0.5, 12.0, 0.1) var ray_length: float = 5.0

var _target: RigidBody3D
var _quality_enabled: bool = true
var _ground_visible: bool = false


func _ready() -> void:
	_target = get_node_or_null(target_path) as RigidBody3D
	set_as_top_level(true)
	add_to_group(&"tank_shadows")
	if has_node("/root/GraphicsSettings"):
		_quality_enabled = get_node("/root/GraphicsSettings").is_enabled(
			&"shadow_under_tank"
		)


func _physics_process(_delta: float) -> void:
	if _target == null:
		visible = false
		return
	var from := _target.global_position + Vector3.UP * 1.4
	var to := from + Vector3.DOWN * ray_length
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	query.exclude = [_target.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	_ground_visible = not hit.is_empty()
	visible = _quality_enabled and _ground_visible
	if not _ground_visible:
		return

	var normal: Vector3 = hit["normal"].normalized()
	var forward := -_target.global_basis.z
	forward = forward.slide(normal).normalized()
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	var right := forward.cross(normal).normalized()
	global_basis = Basis(right, normal, -forward).orthonormalized()
	global_position = hit["position"] + normal * 0.025


func set_quality_enabled(enabled: bool) -> void:
	_quality_enabled = enabled
	visible = _quality_enabled and _ground_visible
