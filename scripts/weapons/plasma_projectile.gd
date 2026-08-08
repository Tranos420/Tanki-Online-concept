class_name PlasmaProjectile
extends Node3D

var direction: Vector3
var speed: float
var remaining_range: float
var impact_impulse: float
var damage: float
var owner_body: RigidBody3D
var radius: float


func configure(
	shot_direction: Vector3,
	shot_speed: float,
	max_range: float,
	impulse: float,
	shot_damage: float,
	body: RigidBody3D,
	projectile_radius: float
) -> void:
	direction = shot_direction.normalized()
	speed = shot_speed
	remaining_range = max_range
	impact_impulse = impulse
	damage = shot_damage
	owner_body = body
	radius = projectile_radius
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.8, 1.0, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.05, 0.55, 1.0, 1.0)
	material.emission_energy_multiplier = 4.0
	sphere.material = material
	mesh_instance.mesh = sphere
	add_child(mesh_instance)


func _physics_process(delta: float) -> void:
	var travel := minf(speed * delta, remaining_range)
	var from := global_position
	var to := from + direction * travel
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if owner_body != null:
		query.exclude = [owner_body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider := hit["collider"] as CollisionObject3D
		var hit_position: Vector3 = hit["position"]
		if collider is RigidBody3D:
			(collider as RigidBody3D).apply_impulse(
				direction * impact_impulse,
				hit_position - (collider as RigidBody3D).global_position
			)
		if collider != null and collider.has_method("apply_damage"):
			collider.call("apply_damage", damage, owner_body)
		queue_free()
		return
	global_position = to
	remaining_range -= travel
	if remaining_range <= 0.0:
		queue_free()
