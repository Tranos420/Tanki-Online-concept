class_name TrackDustPuff
extends Sprite3D


var lifetime: float = 1.38
var _elapsed: float = 0.0
var _drift: Vector3 = Vector3.ZERO
var _base_scale: float = 0.7


func configure(texture_value: Texture2D, velocity_hint: Vector3, size: float) -> void:
	texture = texture_value
	hframes = 1
	frame = 0
	pixel_size = 0.0125
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	double_sided = true
	shaded = false
	transparent = true
	modulate = Color(0.84, 0.77, 0.64, 0.42)
	_base_scale = size
	scale = Vector3.ONE * _base_scale
	rotation.z = randf_range(-PI, PI)
	_drift = -velocity_hint * 0.040 + Vector3(
		randf_range(-0.28, 0.28), randf_range(0.34, 0.58), randf_range(-0.28, 0.28)
	)


func _process(delta: float) -> void:
	_elapsed += delta
	var ratio := clampf(_elapsed / lifetime, 0.0, 1.0)
	global_position += _drift * delta
	rotation.z += delta * 0.22
	modulate.a = 0.42 * (1.0 - smoothstep(0.18, 1.0, ratio))
	scale = Vector3.ONE * _base_scale * lerpf(0.68, 2.05, smoothstep(0.0, 1.0, ratio))
	if ratio >= 1.0:
		queue_free()
