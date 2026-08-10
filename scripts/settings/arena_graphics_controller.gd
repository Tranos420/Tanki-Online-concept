class_name ArenaGraphicsController
extends Node


@export var world_environment_path: NodePath
@export var sun_path: NodePath

var _world_environment: WorldEnvironment
var _sun: DirectionalLight3D
var _automatic_timer: float = 0.0
var _last_automatic_high_quality: bool = true


func _ready() -> void:
	_world_environment = get_node_or_null(world_environment_path) as WorldEnvironment
	_sun = get_node_or_null(sun_path) as DirectionalLight3D
	GraphicsSettings.setting_changed.connect(_on_setting_changed)
	for setting: StringName in GraphicsSettings.get_settings():
		_apply_setting(setting, GraphicsSettings.is_enabled(setting))
	if GraphicsSettings.is_enabled(&"automatic_graphics_quality"):
		_apply_automatic_quality()


func _process(delta: float) -> void:
	if not GraphicsSettings.is_enabled(&"automatic_graphics_quality"):
		return
	_automatic_timer += delta
	if _automatic_timer < 4.0:
		return
	_automatic_timer = 0.0
	_apply_automatic_quality()


func _on_setting_changed(setting: StringName, enabled: bool) -> void:
	_apply_setting(setting, enabled)
	if setting == &"automatic_graphics_quality" and enabled:
		_apply_automatic_quality()


func _apply_setting(setting: StringName, enabled: bool) -> void:
	match setting:
		&"dynamic_shadows":
			if _sun != null:
				_sun.shadow_enabled = enabled
		&"dynamic_lighting":
			if _sun != null:
				_sun.visible = enabled
		&"light_from_tank":
			for light: Node in get_tree().get_nodes_in_group(&"dynamic_weapon_lights"):
				if light is Light3D:
					(light as Light3D).visible = enabled
		&"shadow_under_tank":
			for node: Node in get_tree().get_nodes_in_group(&"tank_shadows"):
				if node.has_method("set_quality_enabled"):
					node.call("set_quality_enabled", enabled)
		&"alternate_paint_blending":
			for node: Node in get_tree().get_nodes_in_group(&"tank_visuals"):
				if node.has_method("set_alternate_paint_blending"):
					node.call("set_alternate_paint_blending", enabled)
		&"deep_shadows":
			if _sun != null:
				_sun.shadow_opacity = 1.0 if enabled else 0.62
			if _world_environment != null and _world_environment.environment != null:
				_world_environment.environment.ambient_light_energy = (
					0.54 if enabled else 0.72
				)
		&"fog":
			if _world_environment != null and _world_environment.environment != null:
				var environment := _world_environment.environment
				environment.fog_enabled = enabled
				environment.fog_light_color = Color(0.39, 0.46, 0.49)
				environment.fog_density = 0.012
				environment.fog_sky_affect = 0.72
		&"antialiasing":
			get_viewport().msaa_3d = (
				Viewport.MSAA_4X if enabled else Viewport.MSAA_DISABLED
			)
		_:
			pass


func _apply_automatic_quality() -> void:
	var fps := Engine.get_frames_per_second()
	var high_quality := _last_automatic_high_quality
	if fps > 0:
		if _last_automatic_high_quality and fps < 48:
			high_quality = false
		elif not _last_automatic_high_quality and fps > 57:
			high_quality = true
	_last_automatic_high_quality = high_quality
	GraphicsSettings.apply_automatic_preset(high_quality)
