class_name RailgunBeam
extends Node3D


@export_range(0.02, 0.5, 0.01) var duration: float = 0.14
var _elapsed: float = 0.0
var _sprites: Array[Sprite3D] = []


func configure(
	start: Vector3,
	finish: Vector3,
	beam_texture: Texture2D,
	pixel_size: float,
	tint: Color
) -> void:
	var direction := finish - start
	var length := direction.length()
	if length <= 0.01:
		queue_free()
		return
	direction /= length
	global_position = (start + finish) * 0.5
	var reference_up := Vector3.UP
	if absf(direction.dot(reference_up)) > 0.96:
		reference_up = Vector3.RIGHT
	var right := reference_up.cross(direction).normalized()
	var normal := right.cross(direction).normalized()
	_create_plane(beam_texture, pixel_size, tint, right, direction, normal, length)
	_create_plane(beam_texture, pixel_size, tint, normal, direction, -right, length)


func _create_plane(
	beam_texture: Texture2D,
	pixel_size: float,
	tint: Color,
	local_x: Vector3,
	local_y: Vector3,
	local_z: Vector3,
	length: float
) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = beam_texture
	sprite.pixel_size = pixel_size
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.double_sided = true
	sprite.shaded = false
	sprite.transparent = true
	sprite.modulate = tint
	sprite.basis = Basis(local_x, local_y, local_z).orthonormalized()
	var texture_length := maxf(beam_texture.get_height() * pixel_size, 0.01)
	sprite.scale = Vector3(1.0, length / texture_length, 1.0)
	add_child(sprite)
	_sprites.append(sprite)


func _process(delta: float) -> void:
	_elapsed += delta
	var ratio := clampf(_elapsed / duration, 0.0, 1.0)
	for sprite: Sprite3D in _sprites:
		sprite.modulate.a = 1.0 - smoothstep(0.15, 1.0, ratio)
	if ratio >= 1.0:
		queue_free()
