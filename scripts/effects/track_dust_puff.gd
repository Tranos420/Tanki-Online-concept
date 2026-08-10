class_name TrackDustPuff
extends Sprite3D


var lifetime: float = 1.15
var _elapsed: float = 0.0
var _drift: Vector3 = Vector3.ZERO
var _base_scale: float = 0.7


func configure(texture_value: Texture2D, velocity_hint: Vector3, size: float) -> void:
	texture = texture_value
	hframes = 1
	frame = 0
	pixel_size = 0.0105
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	double_sided = true
	shaded = true
	transparent = true
	modulate = Color(0.78, 0.71, 0.60, 0.24)
	_base_scale = size
	scale = Vector3.ONE * _base_scale
	_drift = -velocity_hint * 0.055 + Vector3(
		randf_range(-0.12, 0.12), randf_range(0.08, 0.18), randf_range(-0.12, 0.12)
	)


func _process(delta: float) -> void:
	_elapsed += delta
	var ratio := clampf(_elapsed / lifetime, 0.0, 1.0)
	global_position += _drift * delta
	modulate.a = 0.24 * (1.0 - smoothstep(0.10, 1.0, ratio))
	scale = Vector3.ONE * _base_scale * lerpf(0.72, 1.48, ratio)
	if ratio >= 1.0:
		queue_free()
