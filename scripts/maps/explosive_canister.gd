extends StaticBody3D

const EXPLOSION_TEXTURE := "res://assets/local_generated/death/explosion.png"

@export var accent_color: Color = Color(0.92, 0.30, 0.10)
@export_range(10.0, 300.0, 1.0) var maximum_health: float = 80.0
@export_range(2.0, 20.0, 0.5) var blast_radius: float = 8.5
@export_range(0.0, 200.0, 1.0) var blast_damage: float = 46.0
@export_range(0.0, 10000.0, 10.0) var blast_impulse: float = 1850.0

var _health: float
var _destroyed: bool = false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group(&"damageable_props")
	add_to_group(&"interactive_map_elements")
	_health = maximum_health
	_build_visual()


func _build_visual() -> void:
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.20, 0.24, 0.25)
	body_material.metallic = 0.58
	body_material.roughness = 0.46
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.72
	body_mesh.bottom_radius = 0.72
	body_mesh.height = 2.20
	body_mesh.radial_segments = 20
	body_mesh.material = body_material
	var body_visual := MeshInstance3D.new()
	body_visual.name = "IndustrialCanister"
	body_visual.mesh = body_mesh
	add_child(body_visual)
	var band_material := StandardMaterial3D.new()
	band_material.albedo_color = accent_color
	band_material.metallic = 0.24
	band_material.roughness = 0.52
	for y_value in [-0.62, 0.62]:
		var band_mesh := CylinderMesh.new()
		band_mesh.top_radius = 0.77
		band_mesh.bottom_radius = 0.77
		band_mesh.height = 0.16
		band_mesh.radial_segments = 20
		band_mesh.material = band_material
		var band := MeshInstance3D.new()
		band.mesh = band_mesh
		band.position.y = y_value
		add_child(band)
	var shape := CylinderShape3D.new()
	shape.radius = 0.78
	shape.height = 2.20
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)


func apply_damage(amount: float, attacker: TankController = null, _zone: String = "prop") -> void:
	if _destroyed or amount <= 0.0:
		return
	_health -= amount
	if _health <= 0.0:
		_explode(attacker)


func _explode(attacker: TankController) -> void:
	if _destroyed:
		return
	_destroyed = true
	for node: Node in get_tree().get_nodes_in_group(&"damageable_tanks"):
		var tank := node as TankController
		if tank == null or not tank.is_alive:
			continue
		var offset := tank.get_aim_point() - global_position
		var distance := offset.length()
		if distance > blast_radius:
			continue
		var falloff := lerpf(1.0, 0.28, distance / blast_radius)
		tank.apply_damage(blast_damage * falloff, attacker)
		if offset.length_squared() > 0.01:
			tank.apply_weapon_impact(
				offset.normalized() * blast_impulse * falloff,
				tank.get_aim_point() - tank.global_position
			)
	# Nearby fuel canisters can chain-react. Their authored positions keep every
	# chain beside a combat lane rather than turning the whole arena into a trap.
	for node: Node in get_tree().get_nodes_in_group(&"damageable_props"):
		var prop := node as Node3D
		if prop == null or prop == self or not prop.has_method("apply_damage"):
			continue
		var prop_distance := prop.global_position.distance_to(global_position)
		if prop_distance > blast_radius:
			continue
		var prop_falloff := lerpf(1.0, 0.35, prop_distance / blast_radius)
		prop.call("apply_damage", blast_damage * prop_falloff, attacker)
	_spawn_original_explosion()
	queue_free()


func _spawn_original_explosion() -> void:
	if not ResourceLoader.exists(EXPLOSION_TEXTURE):
		return
	var effect := ImpactFlipbook.new()
	effect.configure(
		load(EXPLOSION_TEXTURE) as Texture2D,
		17,
		34.0,
		0.0065,
		Color(1.0, 0.58, 0.24, 1.0)
	)
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	parent.add_child(effect)
	effect.global_position = global_position + Vector3.UP * 0.75
