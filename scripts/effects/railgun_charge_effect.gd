class_name RailgunChargeEffect
extends Node3D


var _sprites: Array[Sprite3D] = []
var _charge_duration: float = 1.0
var _elapsed: float = 0.0
var _tint: Color = Color.WHITE
var _charge_light: OmniLight3D


func configure(textures: Array[Texture2D], charge_duration: float, tint: Color) -> void:
	_charge_duration = maxf(charge_duration, 0.05)
	_tint = tint
	for index in textures.size():
		var sprite := Sprite3D.new()
		sprite.texture = textures[index]
		sprite.pixel_size = 0.0066 + index * 0.00045
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.double_sided = true
		sprite.shaded = false
		sprite.transparent = true
		sprite.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		sprite.scale = Vector3.ONE * 0.18
		# Keep the charge bloom seated just inside the barrel instead of floating
		# in front of the muzzle marker.
		sprite.position = Vector3(0.0, 0.0, 0.015 + index * 0.006)
		add_child(sprite)
		_sprites.append(sprite)
	position = Vector3(0.0, 0.0, 0.105)
	if not has_node("/root/GraphicsSettings") or get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank"):
		_charge_light = OmniLight3D.new()
		_charge_light.light_color = Color(tint.r, tint.g, tint.b)
		_charge_light.light_energy = 0.0
		_charge_light.omni_range = 4.8
		_charge_light.shadow_enabled = false
		add_child(_charge_light)
		_charge_light.add_to_group(&"dynamic_weapon_lights")


func _process(delta: float) -> void:
	_elapsed += delta
	var charge_ratio := clampf(_elapsed / _charge_duration, 0.0, 1.0)
	if _charge_light != null:
		_charge_light.light_energy = lerpf(0.04, 1.35, charge_ratio * charge_ratio)
	# The three supplied textures are consecutive charge stages. They now bloom
	# in order instead of spinning as three unrelated overlays.
	var stage_ranges := [Vector2(0.00, 0.54), Vector2(0.30, 0.84), Vector2(0.66, 1.00)]
	for index in _sprites.size():
		var sprite := _sprites[index]
		var stage: Vector2 = stage_ranges[index]
		var stage_ratio := clampf(
			inverse_lerp(stage.x, stage.y, charge_ratio), 0.0, 1.0
		)
		var fade_previous := 1.0
		if index < _sprites.size() - 1:
			fade_previous = 1.0 - smoothstep(stage.y - 0.08, stage.y + 0.14, charge_ratio)
		var pulse := 1.0 + sin(_elapsed * (10.0 + index * 2.0)) * 0.035
		sprite.scale = Vector3.ONE * lerpf(0.18, 0.92 + index * 0.08, stage_ratio) * pulse
		sprite.modulate = Color(
			_tint.r,
			_tint.g,
			_tint.b,
			smoothstep(0.0, 0.32, stage_ratio) * fade_previous
		)

	if _elapsed <= _charge_duration:
		return
	var release_ratio := (_elapsed - _charge_duration) / 0.32
	for index in _sprites.size():
		var sprite := _sprites[index]
		if index == 2:
			sprite.scale = Vector3.ONE * lerpf(1.0, 2.1, clampf(release_ratio, 0.0, 1.0))
		sprite.modulate.a *= 1.0 - clampf(release_ratio, 0.0, 1.0)
	if release_ratio >= 1.0:
		queue_free()
