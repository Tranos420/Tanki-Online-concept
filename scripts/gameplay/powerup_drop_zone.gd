class_name PowerupDropZone
extends Node3D


const TEXTURES := {
	"double_damage": "res://assets/local_generated/powerups/drop_zones/double_damage.webp",
	"double_armor": "res://assets/local_generated/powerups/drop_zones/double_armor.webp",
	"speed_boost": "res://assets/local_generated/powerups/drop_zones/speed_boost.webp",
	"repair_kit": "res://assets/local_generated/powerups/drop_zones/repair_kit.webp",
	"gold_box": "res://assets/local_generated/powerups/drop_zones/gold_box.webp",
}

var kind: String = "double_damage"
var _elapsed: float = 0.0
var _material: StandardMaterial3D
var _mesh: MeshInstance3D
var _expiring: bool = false


func configure(supply_kind: String) -> void:
	kind = supply_kind


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = Color(1.0, 1.0, 1.0, 0.88)
	_material.emission_enabled = true
	_material.emission = Color(0.50, 0.82, 1.0)
	_material.emission_energy_multiplier = 0.65
	var texture_path: String = TEXTURES.get(kind, "")
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		_material.albedo_texture = load(texture_path) as Texture2D

	var plane := PlaneMesh.new()
	plane.size = Vector2(6.6, 6.6)
	plane.material = _material
	_mesh = MeshInstance3D.new()
	_mesh.name = "SupplyDropZone"
	_mesh.mesh = plane
	_mesh.position.y = 0.035
	add_child(_mesh)


func _process(delta: float) -> void:
	_elapsed += delta
	if _mesh == null or _expiring:
		return
	var pulse := 0.78 + sin(_elapsed * 3.2) * 0.12
	var color := _material.albedo_color
	color.a = pulse
	_material.albedo_color = color
	_mesh.rotation.y += delta * 0.18


func expire(duration: float = 2.0) -> void:
	if _expiring:
		return
	_expiring = true
	if _mesh == null or _material == null:
		queue_free()
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(_mesh, "scale", Vector3.ONE * 1.35, duration)
	tween.tween_property(_material, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(queue_free)
