class_name TankTrackDust
extends Node3D


@export var tank_path: NodePath = NodePath("..")
@export_range(0.02, 0.5, 0.01) var spawn_interval: float = 0.052

var _tank: TankController
var _texture: Texture2D
var _timer: float = 0.0


func _ready() -> void:
	_tank = get_node_or_null(tank_path) as TankController
	_texture = _create_flour_dust_texture()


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
		# Two offset grains per track form a powder plume across the tread instead
		# of one exhaust-looking sprite emitted from the centre of the hull.
		_spawn_puff(side, speed, -0.58)
		_spawn_puff(side, speed, 0.48)


func _spawn_puff(side: float, speed: float, along_bias: float) -> void:
	var puff := TrackDustPuff.new()
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	parent.add_child(puff)
	var hull_width_scale := _tank.handling.collider_scale.x if _tank.handling != null else 1.0
	var lateral := _tank.global_basis.x.normalized() * side * 1.12 * hull_width_scale
	var along_track := _tank.global_basis.z.normalized() * (
		along_bias + randf_range(-0.30, 0.30)
	)
	puff.global_position = _tank.global_position + lateral + along_track + Vector3.UP * 0.07
	puff.configure(
		_texture,
		_tank.linear_velocity,
		lerpf(0.58, 0.92, clampf(speed / 14.0, 0.0, 1.0))
	)


func _create_flour_dust_texture() -> Texture2D:
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var uv := Vector2(float(x), float(y)) / 95.0
			var radial := maxf(1.0 - uv.distance_to(Vector2(0.5, 0.5)) * 2.0, 0.0)
			var grain := fposmod(
				absf(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453),
				1.0
			)
			var powder := smoothstep(0.0, 0.88, radial) * lerpf(0.20, 1.0, grain)
			image.set_pixel(x, y, Color(0.82, 0.75, 0.62, powder * 0.72))
	return ImageTexture.create_from_image(image)
