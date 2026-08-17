extends RigidBody3D

## A lightweight arena prop that can be pushed by tanks and weapon impacts, then
## destroyed by normal weapon damage.  It deliberately uses the same collision
## path as tanks so every turret interacts with it without special-case code.

var maximum_health: float = 120.0
var current_health: float = 120.0
var _prop_size: Vector3 = Vector3.ONE
var _prop_material: Material
var _shattering: bool = false


func configure(
	size_value: Vector3,
	material_value: Material,
	health_value: float,
	mass_value: float,
	pushable: bool
) -> void:
	_prop_size = size_value
	_prop_material = material_value
	maximum_health = maxf(health_value, 1.0)
	current_health = maximum_health
	mass = maxf(mass_value, 12.0)
	freeze = not pushable
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 8
	collision_layer = 1
	collision_mask = 3

	var shape_node := CollisionShape3D.new()
	shape_node.name = "PropCollision"
	var shape := BoxShape3D.new()
	shape.size = size_value
	shape_node.shape = shape
	add_child(shape_node)

	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "PropMesh"
	var mesh := BoxMesh.new()
	mesh.size = size_value
	mesh.material = material_value
	mesh_node.mesh = mesh
	add_child(mesh_node)


func apply_damage(amount: float, _attacker: TankController = null) -> void:
	if _shattering or amount <= 0.0:
		return
	current_health = maxf(current_health - amount, 0.0)
	if current_health <= 0.0:
		_shattering = true
		call_deferred("_shatter")


func _shatter() -> void:
	if not is_inside_tree():
		return
	var debris_parent := get_parent()
	if debris_parent == null:
		queue_free()
		return
	var debris_size := _prop_size * Vector3(0.42, 0.42, 0.42)
	for debris_index in 4:
		var debris := RigidBody3D.new()
		debris.name = "%s_Debris%d" % [name, debris_index]
		debris.mass = maxf(mass * 0.12, 8.0)
		debris.collision_layer = 1
		debris.collision_mask = 3
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = debris_size
		shape_node.shape = shape
		debris.add_child(shape_node)
		var mesh_node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = debris_size
		mesh.material = _prop_material
		mesh_node.mesh = mesh
		debris.add_child(mesh_node)
		debris_parent.add_child(debris)
		var side_x := -1.0 if debris_index % 2 == 0 else 1.0
		var side_z := -1.0 if debris_index < 2 else 1.0
		debris.global_position = global_position + Vector3(
			side_x * _prop_size.x * 0.24,
			maxf(_prop_size.y * 0.22, 0.35),
			side_z * _prop_size.z * 0.24
		)
		debris.apply_central_impulse(Vector3(side_x * 82.0, 105.0, side_z * 82.0))
		get_tree().create_timer(12.0).timeout.connect(debris.queue_free)
	queue_free()
