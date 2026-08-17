class_name MapMaterials
extends RefCounted

const RuntimeAssets = preload("res://scripts/assets/runtime_asset_loader.gd")

const CONCRETE_PATH := "res://assets/local_generated/maps/internet/concrete_wall_007_diff_1k.jpg"
const METAL_PATH := "res://assets/local_generated/maps/internet/metal_plate_diff_1k.jpg"


static func textured(
	path: String,
	roughness: float,
	metallic: float = 0.0,
	uv_scale: float = 4.0,
	tint: Color = Color.WHITE
) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = RuntimeAssets.load_texture(path)
	material.albedo_color = tint
	material.roughness = roughness
	material.metallic = metallic
	material.uv1_scale = Vector3.ONE * uv_scale
	return material
