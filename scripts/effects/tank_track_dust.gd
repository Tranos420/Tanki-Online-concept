class_name TankTrackDust
extends Node3D


@export var tank_path: NodePath = NodePath("..")
@export_range(0.02, 0.5, 0.01) var spawn_interval: float = 0.085

var _tank: TankController
var _texture: Texture2D
var _timer: float = 0.0


func _ready() -> void:
	_tank = get_node_or_null(tank_path) as TankController
	_texture = _create_soft_dust_texture()


func _process(delta: float) -> void:
	if _tank == null or _texture == null or not _tank.is_alive:
		return
	if has_node("/root/GraphicsSettings") and not get_node("/root/GraphicsSettings").is_enabled(&"soft_particles"):
		return
	_timer -= delta
	var speed := _tank.linear_velocity.slide(Vector3.UP).length()
	if not _tank.last_grounded or speed < 0.85 or _timer > 0.0:
		return
	_timer = lerpf(spawn_interval * 1.45, spawn_interval * 0.70, clampf(speed / 14.0, 0.0, 1.0))
	for side in [-1.0, 1.0]:
		_spawn_puff(side, speed)


func _spawn_puff(side: float, speed: float) -> void:
	var puff := TrackDustPuff.new()
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	parent.add_child(puff)
	var hull_width_scale := _tank.handling.collider_scale.x if _tank.handling != null else 1.0
	var lateral := _tank.global_basis.x.normalized() * side * 1.05 * hull_width_scale
	var along_track := _tank.global_basis.z.normalized() * randf_range(-0.72, 0.74)
	puff.global_position = _tank.global_position + lateral + along_track + Vector3.UP * 0.09
	puff.configure(_texture, _tank.linear_velocity, lerpf(0.34, 0.56, clampf(speed / 14.0, 0.0, 1.0)))


func _create_soft_dust_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.76, 0.69, 0.57, 0.34))
	gradient.set_color(1, Color(0.76, 0.69, 0.57, 0.0))
	var texture_value := GradientTexture2D.new()
	texture_value.width = 96
	texture_value.height = 96
	texture_value.fill = GradientTexture2D.FILL_RADIAL
	texture_value.fill_from = Vector2(0.5, 0.5)
	texture_value.fill_to = Vector2(1.0, 0.5)
	texture_value.gradient = gradient
	return texture_value
