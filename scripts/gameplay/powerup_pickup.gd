class_name PowerupPickup
extends Area3D

const COLORS := {
	"double_damage": Color(1.0, 0.22, 0.10),
	"double_armor": Color(0.10, 0.62, 1.0),
	"speed_boost": Color(0.20, 1.0, 0.42),
	"repair_kit": Color(0.30, 1.0, 0.52),
	"gold_box": Color(1.0, 0.78, 0.10),
}
const LABELS := {
	"double_damage": "2× DMG",
	"double_armor": "2× ARMOR",
	"speed_boost": "+20% SPEED",
	"repair_kit": "REPAIR KIT",
	"gold_box": "GOLD BOX",
}
const BOX_MODEL_PATH := "res://assets/local_generated/powerups/box.glb"
const PARACHUTE_TEXTURE_PATH := "res://assets/local_generated/powerups/parachute.jpg"
const PARACHUTE_INSIDE_TEXTURE_PATH := "res://assets/local_generated/powerups/parachute_inside.jpg"
const PICKUP_SOUND_PATHS := {
	"double_damage": "res://assets/local_generated/powerups/pickup_double_damage.mp3",
	"double_armor": "res://assets/local_generated/powerups/pickup_double_armor.mp3",
	"speed_boost": "res://assets/local_generated/powerups/pickup_speed_boost.mp3",
	"repair_kit": "res://assets/local_generated/powerups/pickup_repair_kit.mp3",
	"gold_box": "",
}
const PICKUP_SOUND_VOLUME := {
	"double_damage": -2.5,
	"double_armor": -3.5,
	"speed_boost": -4.0,
	"repair_kit": -3.0,
	"gold_box": -2.0,
}
const BOX_TEXTURES := {
	"double_damage": "res://assets/local_generated/powerups/double_damage.jpg",
	"double_armor": "res://assets/local_generated/powerups/double_armor.jpg",
	"speed_boost": "res://assets/local_generated/powerups/speed_boost.jpg",
	"repair_kit": "res://assets/local_generated/powerups/repair.jpg",
	"gold_box": "res://assets/local_generated/powerups/gold/gold_box.jpg",
}

@export_enum("double_damage", "double_armor", "speed_boost", "repair_kit", "gold_box") var kind: String = "double_damage"
@export_range(1.0, 60.0, 1.0) var effect_duration: float = 20.0
@export var ground_height: float = 1.0

var _fall_speed: float = 0.0
var _landed: bool = false
var _life: float = 24.0
var _base_height: float = 1.0
var _mesh_root: Node3D
var _parachute_root: Node3D
var _drop_zone: PowerupDropZone
var _fade_materials: Array[StandardMaterial3D] = []
var _parachute_fade_materials: Array[StandardMaterial3D] = []
var _pickup_light: OmniLight3D
var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = true
	add_to_group(&"supply_pickups")
	body_entered.connect(_on_body_entered)
	_build_visual()
	_base_height = ground_height


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_life -= delta
	if _life <= 0.0:
		if is_instance_valid(_drop_zone):
			_drop_zone.expire(0.8)
		queue_free()
		return
	if not _landed:
		_fall_speed = minf(_fall_speed + 10.5 * delta, 7.2)
		global_position.y -= _fall_speed * delta
		if global_position.y <= ground_height:
			global_position.y = ground_height
			_landed = true
			_fall_speed = 0.0
			_release_parachute()
			return
		if _parachute_root != null:
			var sway_time := Time.get_ticks_msec() * 0.001
			_parachute_root.rotation.z = sin(sway_time * 1.65) * 0.055
			_parachute_root.rotation.x = cos(sway_time * 1.28) * 0.038
		if _mesh_root != null:
			_mesh_root.rotation.z = -sin(Time.get_ticks_msec() * 0.00165) * 0.035
		return
	if _mesh_root != null:
		_mesh_root.rotation.y += delta * 0.85
		_mesh_root.position.y = sin(Time.get_ticks_msec() * 0.0032) * 0.12


func _build_visual() -> void:
	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	var color: Color = COLORS[kind]
	var material := _make_textured_material(BOX_TEXTURES[kind], color)
	var model_scene := load(BOX_MODEL_PATH) as PackedScene if ResourceLoader.exists(BOX_MODEL_PATH) else null
	if model_scene != null:
		var model := model_scene.instantiate() as Node3D
		if model != null:
			_mesh_root.add_child(model)
			# The source 3DS uses centimetre-scale coordinates. The converter now
			# normalizes them at PropVisualRoot. This guard only scales legacy cached
			# imports that do not contain the normalized root.
			var normalized_root := model.find_child(
				"PropVisualRoot", true, false
			) as Node3D
			if normalized_root == null:
				model.scale = Vector3.ONE * 0.01
			_apply_material(model, material)
	else:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.7, 1.7, 1.7)
		mesh.material = material
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = mesh
		_mesh_root.add_child(mesh_instance)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.9, 1.9)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_pickup_light = OmniLight3D.new()
	_pickup_light.light_color = color
	_pickup_light.light_energy = 2.0
	_pickup_light.omni_range = 5.5
	_mesh_root.add_child(_pickup_light)
	_build_parachute()


func _make_textured_material(path: String, fallback_color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color.WHITE
	if ResourceLoader.exists(path):
		material.albedo_texture = load(path) as Texture2D
	else:
		material.albedo_color = fallback_color
	material.roughness = 0.76
	material.metallic = 0.08
	_fade_materials.append(material)
	return material


func _apply_material(root: Node, material: Material) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface_index in mesh_instance.mesh.get_surface_count():
			mesh_instance.set_surface_override_material(surface_index, material)


func _build_parachute() -> void:
	_parachute_root = Node3D.new()
	_parachute_root.name = "OriginalParachute"
	_parachute_root.position = Vector3(0, 3.55, 0)
	add_child(_parachute_root)
	var canopy_material := _make_textured_material(PARACHUTE_TEXTURE_PATH, Color(0.78, 0.84, 0.82))
	canopy_material.cull_mode = BaseMaterial3D.CULL_BACK
	_parachute_fade_materials.append(canopy_material)
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 2.30
	canopy_mesh.height = 1.65
	canopy_mesh.radial_segments = 40
	canopy_mesh.rings = 12
	canopy_mesh.is_hemisphere = true
	canopy_mesh.material = canopy_material
	var canopy := MeshInstance3D.new()
	canopy.name = "ParachuteCanopy"
	canopy.mesh = canopy_mesh
	canopy.scale = Vector3(1.0, 0.64, 1.0)
	_parachute_root.add_child(canopy)
	var inside_material := _make_textured_material(
		PARACHUTE_INSIDE_TEXTURE_PATH,
		Color(0.38, 0.42, 0.42)
	)
	inside_material.cull_mode = BaseMaterial3D.CULL_FRONT
	_parachute_fade_materials.append(inside_material)
	var inside_canopy := MeshInstance3D.new()
	inside_canopy.name = "ParachuteCanopyInside"
	var inside_mesh := SphereMesh.new()
	inside_mesh.radius = 2.28
	inside_mesh.height = 1.62
	inside_mesh.radial_segments = 40
	inside_mesh.rings = 12
	inside_mesh.is_hemisphere = true
	inside_mesh.material = inside_material
	inside_canopy.mesh = inside_mesh
	inside_canopy.scale = Vector3(1.0, 0.64, 1.0)
	_parachute_root.add_child(inside_canopy)
	var cord_material := StandardMaterial3D.new()
	cord_material.albedo_color = Color(0.72, 0.70, 0.62)
	for index in 8:
		var angle := TAU * float(index) / 8.0
		var canopy_point := Vector3(cos(angle) * 1.78, -0.22, sin(angle) * 1.78)
		var box_point := Vector3(cos(angle) * 0.46, -2.90, sin(angle) * 0.46)
		_add_parachute_cord(canopy_point, box_point, cord_material)


func _add_parachute_cord(start: Vector3, finish: Vector3, material: Material) -> void:
	var direction := finish - start
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.018
	mesh.bottom_radius = 0.018
	mesh.height = direction.length()
	mesh.radial_segments = 6
	mesh.material = material
	var cord := MeshInstance3D.new()
	cord.mesh = mesh
	cord.position = (start + finish) * 0.5
	cord.quaternion = Quaternion(Vector3.UP, direction.normalized())
	_parachute_root.add_child(cord)


func _release_parachute() -> void:
	if not is_instance_valid(_parachute_root):
		return
	var parachute := _parachute_root
	_parachute_root = null
	# Keep the canopy owned by this pickup. Detached parachutes survived mode
	# changes and accumulated in the sky in Milestone 10.
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(parachute, "position", parachute.position + Vector3(3.0, 0.72, 1.15), 1.75)
	tween.tween_property(parachute, "rotation", parachute.rotation + Vector3(0.30, 0.42, -0.72), 1.75)
	tween.tween_property(parachute, "scale", Vector3(0.82, 0.20, 0.82), 1.75)
	for material: StandardMaterial3D in _parachute_fade_materials:
		tween.tween_property(material, "albedo_color:a", 0.0, 1.75)
	tween.chain().tween_callback(parachute.queue_free)


func _on_body_entered(body: Node3D) -> void:
	var tank := body as TankController
	if tank == null or not tank.is_alive or _collected:
		return
	_collected = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	for node: Node in find_children("*", "CollisionShape3D", true, false):
		(node as CollisionShape3D).set_deferred("disabled", true)
	if kind == "gold_box":
		tank.collect_currency(1000)
	else:
		tank.activate_powerup(kind, effect_duration)
	_play_pickup_sound()
	if is_instance_valid(_parachute_root):
		_parachute_root.queue_free()
		_parachute_root = null
	if is_instance_valid(_drop_zone):
		_drop_zone.expire(2.0)
	_animate_pickup()


func set_drop_zone(zone: PowerupDropZone) -> void:
	_drop_zone = zone


func _animate_pickup() -> void:
	if _mesh_root == null:
		queue_free()
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(_mesh_root, "position", _mesh_root.position + Vector3.UP * 4.2, 2.0)
	tween.tween_property(_mesh_root, "rotation", _mesh_root.rotation + Vector3(0.18, TAU * 0.85, -0.12), 2.0)
	tween.tween_property(_mesh_root, "scale", Vector3.ONE * 0.82, 2.0)
	for material: StandardMaterial3D in _fade_materials:
		tween.tween_property(material, "albedo_color:a", 0.0, 2.0)
	if _pickup_light != null:
		tween.tween_property(_pickup_light, "light_energy", 0.0, 2.0)
	tween.chain().tween_callback(queue_free)


func _play_pickup_sound() -> void:
	var sound_path: String = PICKUP_SOUND_PATHS.get(kind, "")
	if sound_path.is_empty() or not ResourceLoader.exists(sound_path):
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = load(sound_path) as AudioStream
	player.volume_db = float(PICKUP_SOUND_VOLUME.get(kind, -4.0))
	player.bus = &"SFX"
	player.finished.connect(player.queue_free)
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	parent.add_child(player)
	player.global_position = global_position
	player.play()
