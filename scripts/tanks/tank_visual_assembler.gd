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
var hull_label: String = "Viking / Medium"
var turret_label: String = "Smoky M0"

var _tank_shader: Shader = preload("res://shaders/classic_tank.gdshader")
var _tank_fade_shader: Shader = preload("res://shaders/classic_tank_fade.gdshader")
var _tank_materials: Array[ShaderMaterial] = []
var _hull_materials: Array[ShaderMaterial] = []
var _turret_materials: Array[ShaderMaterial] = []
var _hull_track_materials: Array[ShaderMaterial] = []
var _hull_instance: Node3D
var _turret_instance: Node3D
var _tank: TankController
var _left_track_offset: float = 0.0
var _right_track_offset: float = 0.0
var _death_fade_amount: float = 0.0
var _spawn_ghost_amount: float = 0.0
const DESTROYED_DETAILS_PATH := "res://assets/local_generated/death/dead.jpg"


func _ready() -> void:
	add_to_group(&"tank_visuals")
	_tank = get_parent().get_parent() as TankController
	loaded_successfully = _assemble_visuals()


func _process(delta: float) -> void:
	if _tank == null or _hull_track_materials.is_empty():
		return
	# Wrecks never animate their tracks from residual physics velocity.
	if not _tank.is_alive:
		return
	# Track UVs follow real hull motion, including coasting and differential
	# turning. This works for every M0/M1/M2 hull because surfaces are discovered
	# from the imported material named "track".
	var half_track_width := 1.45
	var left_speed := _tank.last_forward_speed - _tank.last_yaw_speed * half_track_width
	var right_speed := _tank.last_forward_speed + _tank.last_yaw_speed * half_track_width
	_left_track_offset = fposmod(_left_track_offset + left_speed * delta * 0.34, 1.0)
	_right_track_offset = fposmod(_right_track_offset + right_speed * delta * 0.34, 1.0)
	for material: ShaderMaterial in _hull_track_materials:
		if not _is_live_tank_material(material):
			continue
		material.set_shader_parameter("left_track_offset", _left_track_offset)
		material.set_shader_parameter("right_track_offset", _right_track_offset)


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
	_hull_instance = hull_instance
	_apply_classic_material(
		hull_instance,
		hull_details_path,
		hull_lightmap_path,
		hull_paint_path,
		paint_tint,
		true
	)

	var imported_mount := hull_instance.find_child("TurretMount", true, false) as Node3D
	if imported_mount != null:
		turret_pivot.position = turret_pivot.get_parent_node_3d().to_local(
			imported_mount.global_position
		)
		_sync_camera_focus(turret_pivot)
	else:
		push_warning("TurretMount marker missing; using configured fallback position.")

	turret_visual.add_child(turret_instance)
	_turret_instance = turret_instance
	_apply_classic_material(
		turret_instance,
		turret_details_path,
		turret_lightmap_path,
		turret_paint_path,
		paint_tint,
		false
	)

	_sync_muzzle_point(turret_instance, turret_pivot, muzzle_point, true)

	_update_status()
	return true


func replace_hull(
	new_scene_path: String,
	new_details_path: String,
	new_lightmap_path: String,
	new_paint_path: String,
	label: String,
	tint: Color = Color.WHITE
) -> bool:
	var hull_scene := _load_scene(new_scene_path)
	var turret_pivot := get_node_or_null(turret_pivot_path) as Node3D
	if hull_scene == null or turret_pivot == null:
		return false
	if is_instance_valid(_hull_instance):
		remove_child(_hull_instance)
		_hull_instance.queue_free()
	_clear_material_registry(_hull_materials)
	_hull_track_materials.clear()
	var hull_instance := hull_scene.instantiate() as Node3D
	if hull_instance == null:
		return false
	add_child(hull_instance)
	_hull_instance = hull_instance
	move_child(hull_instance, 0)
	_apply_classic_material(
		hull_instance, new_details_path, new_lightmap_path, new_paint_path, tint, true
	)
	_apply_instance_transparency()
	var imported_mount := hull_instance.find_child("TurretMount", true, false) as Node3D
	if imported_mount != null:
		turret_pivot.position = turret_pivot.get_parent_node_3d().to_local(
			imported_mount.global_position
		)
		_sync_camera_focus(turret_pivot)
	hull_label = label
	_update_status()
	return true


func replace_turret(
	new_scene_path: String,
	new_details_path: String,
	new_lightmap_path: String,
	new_paint_path: String,
	label: String,
	tint: Color = Color.WHITE
) -> bool:
	var turret_pivot := get_node_or_null(turret_pivot_path) as Node3D
	var turret_visual := get_node_or_null(turret_visual_path) as Node3D
	var muzzle_point := get_node_or_null(muzzle_point_path) as Marker3D
	var turret_scene := _load_scene(new_scene_path)
	if turret_pivot == null or turret_visual == null or muzzle_point == null or turret_scene == null:
		return false
	if is_instance_valid(_turret_instance):
		turret_visual.remove_child(_turret_instance)
		_turret_instance.queue_free()
	_clear_material_registry(_turret_materials)
	var turret_instance := turret_scene.instantiate() as Node3D
	if turret_instance == null:
		return false
	turret_visual.add_child(turret_instance)
	_turret_instance = turret_instance
	_apply_classic_material(
		turret_instance, new_details_path, new_lightmap_path, new_paint_path, tint, false
	)
	_apply_instance_transparency()
	_sync_muzzle_point(turret_instance, turret_pivot, muzzle_point, false)
	turret_label = label
	_update_status()
	return true


func _update_status() -> void:
	status = "%s + %s loaded" % [hull_label, turret_label]


func _load_scene(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as PackedScene


func _apply_classic_material(
	root: Node,
	details_path: String,
	lightmap_path: String,
	paint_path: String,
	tint: Color = Color.WHITE,
	is_hull: bool = false
) -> void:
	for mesh_instance: MeshInstance3D in _collect_mesh_instances(root):
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		mesh_instance.visible = true
		for surface_index in mesh_instance.mesh.get_surface_count():
			var source_material: Material = mesh_instance.mesh.surface_get_material(surface_index)
			var source_name: String = (
				source_material.resource_name.to_lower()
				if source_material != null
				else ""
			)
			var surface_name: String = String(
				mesh_instance.mesh.surface_get_name(surface_index)
			).to_lower()
			var is_track_surface: bool = (
				is_hull
				and (
					source_name.contains("track")
					or surface_name.contains("track")
					or (
						mesh_instance.mesh.get_surface_count() == 2
						and surface_index == 1
					)
				)
			)
			var material := _create_classic_material(
				details_path,
				lightmap_path,
				paint_path,
				tint,
				is_hull,
				is_track_surface
			)
			mesh_instance.set_surface_override_material(surface_index, material)


func _create_classic_material(
	details_path: String,
	lightmap_path: String,
	paint_path: String,
	tint: Color,
	belongs_to_hull: bool,
	is_track_surface: bool
) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _tank_shader
	material.set_shader_parameter("paint_tint", tint)
	material.set_shader_parameter(
		"alternate_paint_blending",
		_get_alternate_paint_blending()
	)
	material.set_shader_parameter("details_texture", _load_texture(details_path))
	material.set_shader_parameter("lightmap_texture", _load_texture(lightmap_path))
	material.set_shader_parameter("paint_texture", _load_texture(paint_path))
	material.set_shader_parameter("animate_track", is_track_surface)
	material.set_shader_parameter("left_track_offset", _left_track_offset)
	material.set_shader_parameter("right_track_offset", _right_track_offset)
	material.set_shader_parameter("destroyed_texture", _load_texture(DESTROYED_DETAILS_PATH))
	material.set_shader_parameter("destroyed_amount", 0.0)
	material.set_shader_parameter("burn_amount", 0.0)
	material.set_shader_parameter("death_fade_amount", 0.0)
	material.set_shader_parameter("spawn_ghost_amount", 0.0)
	material.set_meta("normal_details_texture", _load_texture(details_path))
	_tank_materials.append(material)
	if is_track_surface:
		_hull_track_materials.append(material)
	if belongs_to_hull:
		_hull_materials.append(material)
	else:
		_turret_materials.append(material)
	return material


func set_destroyed_visual(active: bool) -> void:
	for material: ShaderMaterial in _tank_materials:
		if not _is_live_tank_material(material):
			continue
		material.set_shader_parameter("destroyed_amount", 1.0 if active else 0.0)
		if active:
			material.set_shader_parameter("death_fade_amount", 0.0)


func set_burning_visual(amount: float) -> void:
	for material: ShaderMaterial in _tank_materials:
		if not _is_live_tank_material(material):
			continue
		material.set_shader_parameter("burn_amount", clampf(amount, 0.0, 1.0))


func set_death_fade(amount: float) -> void:
	_death_fade_amount = clampf(amount, 0.0, 1.0)
	for material: ShaderMaterial in _tank_materials:
		if not _is_live_tank_material(material):
			continue
		# The fade shader does not write transparent wreck surfaces to the depth
		# buffer, so the user can see the inner/back geometry during disappearance.
		material.shader = _tank_fade_shader if _death_fade_amount > 0.001 else _tank_shader
		material.set_shader_parameter("death_fade_amount", _death_fade_amount)
	_apply_instance_transparency()


func set_spawn_ghost(amount: float) -> void:
	_spawn_ghost_amount = clampf(amount, 0.0, 0.85)
	for material: ShaderMaterial in _tank_materials:
		if _is_live_tank_material(material):
			material.set_shader_parameter("spawn_ghost_amount", _spawn_ghost_amount)
	_apply_instance_transparency()


func _apply_instance_transparency() -> void:
	for root: Node3D in [_hull_instance, _turret_instance]:
		if not is_instance_valid(root):
			continue
		for mesh: MeshInstance3D in _collect_mesh_instances(root):
			# The shader owns the real smooth fade. Keeping instance transparency at
			# zero avoids applying opacity twice and makes hull/turret disappear as one.
			mesh.transparency = 0.0
			mesh.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if _spawn_ghost_amount > 0.0 or _death_fade_amount > 0.02
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			)


func _load_texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func set_alternate_paint_blending(enabled: bool) -> void:
	for material: ShaderMaterial in _tank_materials:
		if not _is_live_tank_material(material):
			continue
		material.set_shader_parameter("alternate_paint_blending", enabled)


func set_paint_tint(tint: Color) -> void:
	paint_tint = tint
	for material: ShaderMaterial in _tank_materials:
		if _is_live_tank_material(material):
			material.set_shader_parameter("paint_tint", paint_tint)


func _sync_camera_focus(turret_pivot: Node3D) -> void:
	if _tank == null or turret_pivot == null:
		return
	var camera_pivot := _tank.get_node_or_null("CameraPivot") as Marker3D
	if camera_pivot == null:
		return
	# Keep the same framing used by Viking, but anchor it to the actual imported
	# turret mount. Mammoth's mount is 1.28 m behind the old fixed camera marker.
	camera_pivot.position = (
		_tank.to_local(turret_pivot.global_position) + Vector3(0.0, 0.25, -0.09)
	)


func _sync_muzzle_point(
	turret_instance: Node3D,
	turret_pivot: Node3D,
	muzzle_point: Marker3D,
	warn_if_missing: bool
) -> void:
	var imported_muzzle := turret_instance.find_child("MuzzlePoint", true, false) as Node3D
	if imported_muzzle == null:
		if warn_if_missing:
			push_warning("MuzzlePoint marker missing; using configured fallback position.")
		return
	var muzzle_global := imported_muzzle.global_position
	var alternate_muzzle := turret_instance.find_child(
		"MuzzlePointAlternate", true, false
	) as Node3D
	if alternate_muzzle != null:
		muzzle_global = (muzzle_global + alternate_muzzle.global_position) * 0.5
	muzzle_point.position = turret_pivot.to_local(muzzle_global)


func _get_alternate_paint_blending() -> bool:
	if not has_node("/root/GraphicsSettings"):
		return false
	return get_node("/root/GraphicsSettings").is_enabled(
		&"alternate_paint_blending"
	)


func _is_live_tank_material(material: ShaderMaterial) -> bool:
	return (
		is_instance_valid(material)
		and material.shader != null
		and (material.shader == _tank_shader or material.shader == _tank_fade_shader)
	)


func _clear_material_registry(materials: Array[ShaderMaterial]) -> void:
	for material: ShaderMaterial in materials:
		_tank_materials.erase(material)
	materials.clear()


func get_visible_mesh_summary() -> Dictionary:
	var hull_meshes := _count_visible_meshes(_hull_instance)
	var turret_meshes := _count_visible_meshes(_turret_instance)
	return {
		"hull_meshes": hull_meshes,
		"turret_meshes": turret_meshes,
		"hull_materials": _hull_materials.size(),
		"turret_materials": _turret_materials.size(),
	}


func _count_visible_meshes(root: Node3D) -> int:
	if not is_instance_valid(root) or not root.is_visible_in_tree():
		return 0
	var count := 0
	for mesh_instance: MeshInstance3D in _collect_mesh_instances(root):
		if (
			mesh_instance != null
			and mesh_instance.mesh != null
			and mesh_instance.is_visible_in_tree()
		):
			count += 1
	return count


func _collect_mesh_instances(root: Node) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		meshes.append(root as MeshInstance3D)
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh != null:
			meshes.append(mesh)
	return meshes
