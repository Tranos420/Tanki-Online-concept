class_name TankDeathExplosion
extends Node3D


const EXPLOSION_PATH := "res://assets/local_generated/death/explosion.png"
const SHOCK_WAVE_PATH := "res://assets/local_generated/death/shock_wave.png"
const SMOKE_PATH := "res://assets/local_generated/death/smoke.png"
const SOUND_PATH := "res://assets/local_generated/death/explosion-tnk.mp3"

var _elapsed: float = 0.0
var _explosion: Sprite3D
var _shock_wave: Sprite3D
var _smoke: Sprite3D
var _flash: OmniLight3D


func _ready() -> void:
	_explosion = _make_flipbook(EXPLOSION_PATH, 17, 0.018, Vector3(0, 1.45, 0))
	_shock_wave = _make_flipbook(SHOCK_WAVE_PATH, 16, 0.016, Vector3(0, 0.72, 0))
	_smoke = _make_flipbook(SMOKE_PATH, 20, 0.014, Vector3(0, 1.65, 0))
	if _explosion != null:
		_explosion.scale = Vector3.ONE * 1.45
	if _shock_wave != null:
		_shock_wave.scale = Vector3(1.10, 0.42, 1.0)
	if _smoke != null:
		_smoke.scale = Vector3.ONE * 1.15
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.47, 0.12)
	_flash.light_energy = 5.4
	_flash.omni_range = 8.0
	add_child(_flash)
	_flash.add_to_group(&"dynamic_weapon_lights")
	_play_sound()


func _make_flipbook(
	path: String,
	frames: int,
	pixel_size: float,
	local_position: Vector3
) -> Sprite3D:
	if not ResourceLoader.exists(path):
		return null
	var sprite := Sprite3D.new()
	sprite.texture = load(path) as Texture2D
	sprite.hframes = frames
	sprite.pixel_size = pixel_size
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.double_sided = true
	sprite.shaded = false
	sprite.transparent = true
	sprite.position = local_position
	add_child(sprite)
	return sprite


func _process(delta: float) -> void:
	_elapsed += delta
	_update_flipbook(_explosion, 17, 34.0)
	_update_flipbook(_shock_wave, 16, 29.0)
	_update_flipbook(_smoke, 20, 23.0)
	if _explosion != null:
		_explosion.modulate.a = 1.0 - smoothstep(0.42, 0.68, _elapsed)
		_explosion.scale = Vector3.ONE * lerpf(1.45, 2.05, clampf(_elapsed / 0.62, 0.0, 1.0))
	if _shock_wave != null:
		_shock_wave.modulate.a = 1.0 - smoothstep(0.28, 0.76, _elapsed)
		_shock_wave.scale = Vector3(
			lerpf(1.1, 3.8, clampf(_elapsed / 0.72, 0.0, 1.0)),
			0.42,
			1.0
		)
	if _smoke != null:
		_smoke.position.y += delta * 1.15
		_smoke.modulate.a = 1.0 - smoothstep(0.58, 1.18, _elapsed)
		_smoke.scale = Vector3.ONE * lerpf(1.15, 1.9, clampf(_elapsed / 1.1, 0.0, 1.0))
	if _flash != null:
		_flash.light_energy = lerpf(5.4, 0.0, clampf(_elapsed / 0.42, 0.0, 1.0))
	# Keep the owner alive longer than the complete 2.12 s source sound. The old
	# 1.25 s lifetime deleted the AudioStreamPlayer3D and audibly cut its tail.
	if _elapsed >= 2.35:
		queue_free()


func _update_flipbook(sprite: Sprite3D, frames: int, fps: float) -> void:
	if sprite == null:
		return
	sprite.frame = mini(floori(_elapsed * fps), frames - 1)


func _play_sound() -> void:
	if not ResourceLoader.exists(SOUND_PATH):
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = load(SOUND_PATH) as AudioStream
	player.volume_db = -2.0
	player.bus = &"SFX"
	player.max_distance = 120.0
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
