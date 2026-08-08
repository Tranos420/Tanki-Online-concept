class_name TankVisualAssembler
extends Node3D


@export_file("*.glb") var hull_scene_path: String
@export_file("*.glb") var turret_scene_path: String
@export_file("*.png", "*.jpg", "*.webp") var hull_details_path: String
@export_file("*.png", "*.jpg", "*.webp") var hull_lightmap_path: String
@export_file("*.png", "*.jpg", "*.webp") var hull_paint_path: String
@export_file("*.png", "*.jpg", "*.webp") var turret_details_path: String
@export_file("*.png", "*.jpg", "*.webp") var turret_lightmap_path: String
@export_file("*.png", "*.jpg", "*.webp") var turret_paint_path: String
@export var turret_pivot_path: NodePath
@export var turret_visual_path: NodePath
@export var muzzle_point_path: NodePath
@export var paint_tint: Color = Color.WHITE

var status: String = "Waiting for model import"
var loaded_successfully: bool = false

var _tank_shader: Shader = preload("res://shaders/classic_tank.gdshader")
var _tank_materials: Array[ShaderMaterial] = []


func _ready() -> void:
	add_to_group(&"tank_visuals")
	loaded_successfully = _assemble_visuals()


func _assemble_visuals() -> bool:
	var turret_pivot := get_node_or_null(turret_pivot_path) as Node3D
	var turret_visual := get_node_or_null(turret_visual_path) as Node3D
	var muzzle_point := get_node_or_null(muzzle_point_path) as Marker3D
	if turret_pivot == null or turret_visual == null or muzzle_point == null:
		status = "Invalid tank visual node paths"
		push_error(status)
		return false

	var hull_scene := _load_scene(hull_scene_path)
	var turret_scene := _load_scene(turret_scene_path)
	if hull_scene == null or turret_scene == null:
		status = "Real hull/turret assets missing — run tools/import_to_assets.cjs"
		push_warning(status)
		return false

	var hull_instance := hull_scene.instantiate() as Node3D
	var turret_instance := turret_scene.instantiate() as Node3D
	if hull_instance == null or turret_instance == null:
		status = "Imported GLB root is not Node3D"
		push_error(status)
		return false

	add_child(hull_instance)
	_apply_classic_material(
		hull_instance,
		hull_details_path,
		hull_lightmap_path,
		hull_paint_path
	)

	var imported_mount := hull_instance.find_child("TurretMount", true, false) as Node3D
	if imported_mount != null:
		turret_pivot.position = turret_pivot.get_parent_node_3d().to_local(
			imported_mount.global_position
		)
	else:
		push_warning("TurretMount marker missing; using configured fallback position.")

	turret_visual.add_child(turret_instance)
	_apply_classic_material(
		turret_instance,
		turret_details_path,
		turret_lightmap_path,
		turret_paint_path
	)

	var imported_muzzle := turret_instance.find_child("MuzzlePoint", true, false) as Node3D
	if imported_muzzle != null:
		muzzle_point.position = turret_pivot.to_local(imported_muzzle.global_position)
	else:
		push_warning("MuzzlePoint marker missing; using configured fallback position.")

	status = "Viking M0 + Smoky M0 real models loaded"
	return true


func replace_turret(
	new_scene_path: String,
	new_details_path: String,
	new_lightmap_path: String,
	new_paint_path: String,
	label: String
) -> bool:
	var turret_pivot := get_node_or_null(turret_pivot_path) as Node3D
	var turret_visual := get_node_or_null(turret_visual_path) as Node3D
	var muzzle_point := get_node_or_null(muzzle_point_path) as Marker3D
	var turret_scene := _load_scene(new_scene_path)
	if turret_pivot == null or turret_visual == null or muzzle_point == null or turret_scene == null:
		return false
	for child in turret_visual.get_children():
		child.queue_free()
	var turret_instance := turret_scene.instantiate() as Node3D
	if turret_instance == null:
		return false
	turret_visual.add_child(turret_instance)
	_apply_classic_material(
		turret_instance, new_details_path, new_lightmap_path, new_paint_path
	)
	var imported_muzzle := turret_instance.find_child("MuzzlePoint", true, false) as Node3D
	if imported_muzzle != null:
		muzzle_point.position = turret_pivot.to_local(imported_muzzle.global_position)
	status = "Viking M0 + %s loaded" % label
	return true


func _load_scene(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as PackedScene


func _apply_classic_material(
	root: Node,
	details_path: String,
	lightmap_path: String,
	paint_path: String
) -> void:
	var material := ShaderMaterial.new()
	material.shader = _tank_shader
	material.set_shader_parameter("paint_tint", paint_tint)
	material.set_shader_parameter(
		"alternate_paint_blending",
		_get_alternate_paint_blending()
	)
	material.set_shader_parameter("details_texture", _load_texture(details_path))
	material.set_shader_parameter("lightmap_texture", _load_texture(lightmap_path))
	material.set_shader_parameter("paint_texture", _load_texture(paint_path))
	_tank_materials.append(material)

	var mesh_nodes := root.find_children("*", "MeshInstance3D", true, false)
	for node: Node in mesh_nodes:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface_index in mesh_instance.mesh.get_surface_count():
			mesh_instance.set_surface_override_material(surface_index, material)


func _load_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func set_alternate_paint_blending(enabled: bool) -> void:
	for material: ShaderMaterial in _tank_materials:
		material.set_shader_parameter("alternate_paint_blending", enabled)


func _get_alternate_paint_blending() -> bool:
	if not has_node("/root/GraphicsSettings"):
		return false
	return get_node("/root/GraphicsSettings").is_enabled(
		&"alternate_paint_blending"
	)
