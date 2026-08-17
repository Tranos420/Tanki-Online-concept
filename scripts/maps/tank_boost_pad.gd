extends Area3D

const PAD_TEXTURE := "res://assets/local_generated/powerups/drop_zones/speed_boost.webp"

@export_range(0.5, 8.0, 0.1) var boost_meters_per_second: float = 3.2
@export var pad_size: Vector3 = Vector3(8.0, 0.14, 5.0)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	add_to_group(&"interactive_map_elements")
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.34, 0.92, 0.52)
	if ResourceLoader.exists(PAD_TEXTURE):
		material.albedo_texture = load(PAD_TEXTURE) as Texture2D
		material.albedo_color = Color.WHITE
	material.roughness = 0.54
	material.emission_enabled = true
	material.emission = Color(0.08, 0.42, 0.16)
	material.emission_energy_multiplier = 0.55
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = pad_size
	pad_mesh.material = material
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "TankiSpeedPad"
	mesh_instance.mesh = pad_mesh
	add_child(mesh_instance)
	var shape := BoxShape3D.new()
	shape.size = Vector3(pad_size.x, 0.42, pad_size.z)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.12
	add_child(collision)


func _on_body_entered(body: Node3D) -> void:
	var tank := body as TankController
	if tank == null or not tank.is_alive or tank.spawn_protection_remaining > 0.0:
		return
	var forward := -global_basis.z.normalized()
	forward.y = 0.0
	forward = forward.normalized()
	var vertical := Vector3.UP * tank.linear_velocity.y
	var planar := tank.linear_velocity - vertical
	planar += forward * boost_meters_per_second
	var maximum := tank.handling.maximum_speed * tank.speed_multiplier * 1.22
	if planar.length() > maximum:
		planar = planar.normalized() * maximum
	tank.linear_velocity = planar + vertical
