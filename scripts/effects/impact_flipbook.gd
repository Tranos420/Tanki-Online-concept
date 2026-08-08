class_name ImpactFlipbook
extends Sprite3D


var _frame_count: int = 1
var _frames_per_second: float = 30.0
var _elapsed: float = 0.0
var _duration: float = 1.0


func configure(
	flipbook_texture: Texture2D,
	frame_count: int,
	frames_per_second: float,
	frame_pixel_size: float,
	tint: Color = Color.WHITE
) -> void:
	texture = flipbook_texture
	_frame_count = maxi(frame_count, 1)
	_frames_per_second = maxf(frames_per_second, 1.0)
	_duration = float(_frame_count) / _frames_per_second
	hframes = _frame_count
	frame = 0
	pixel_size = frame_pixel_size
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	double_sided = true
	shaded = false
	transparent = true
	modulate = tint


func _process(delta: float) -> void:
	_elapsed += delta
	var next_frame := floori(_elapsed * _frames_per_second)
	if next_frame >= _frame_count:
		queue_free()
		return
	frame = next_frame
	if _soft_particles_enabled():
		var life_ratio := clampf(1.0 - _elapsed / _duration, 0.0, 1.0)
		modulate.a = smoothstep(0.0, 0.22, life_ratio)
	else:
		modulate.a = 1.0


func _soft_particles_enabled() -> bool:
	if not has_node("/root/GraphicsSettings"):
		return true
	return get_node("/root/GraphicsSettings").is_enabled(&"soft_particles")
