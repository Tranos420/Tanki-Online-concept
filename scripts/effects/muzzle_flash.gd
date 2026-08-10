class_name MuzzleFlash
extends Node3D


@export_range(0.01, 1.0, 0.01) var duration: float = 0.09

var texture: Texture2D:
	set(value):
		texture = value
		_apply_texture()
var pixel_size: float = 0.018:
	set(value):
		pixel_size = value
		_apply_texture()
var tint: Color = Color.WHITE

var _remaining: float = 0.0
var _continuous_glow: bool = false
var _shot_light: OmniLight3D

@onready var vertical_ribbon: Sprite3D = get_node("VerticalRibbon") as Sprite3D
@onready var horizontal_ribbon: Sprite3D = get_node("HorizontalRibbon") as Sprite3D


func _ready() -> void:
	visible = false
	_configure_ribbon(vertical_ribbon, false)
	_configure_ribbon(horizontal_ribbon, true)
	_apply_texture()
	_shot_light = OmniLight3D.new()
	_shot_light.name = "DynamicShotLight"
	_shot_light.light_energy = 0.0
	_shot_light.omni_range = 5.2
	_shot_light.shadow_enabled = false
	add_child(_shot_light)
	_shot_light.add_to_group(&"dynamic_weapon_lights")


func _process(delta: float) -> void:
	if _remaining <= 0.0 and not _continuous_glow:
		return

	_remaining = maxf(_remaining - delta, 0.0)
	var life_ratio := _remaining / duration if duration > 0.0 else 0.0
	if _continuous_glow:
		life_ratio = 0.76 + sin(Time.get_ticks_msec() * 0.014) * 0.12
	var alpha := life_ratio if _soft_particles_enabled() else 1.0
	vertical_ribbon.modulate.a = alpha
	horizontal_ribbon.modulate.a = alpha
	var pulse := 0.82 + sin((1.0 - life_ratio) * PI) * 0.35
	scale = Vector3.ONE * pulse
	_update_dynamic_light(life_ratio)
	if is_zero_approx(_remaining) and not _continuous_glow:
		visible = false
		_update_dynamic_light(0.0)


func play_flash() -> void:
	_remaining = duration
	vertical_ribbon.modulate = tint
	horizontal_ribbon.modulate = tint
	scale = Vector3.ONE * 0.82
	visible = true
	_update_dynamic_light(1.0)


func set_continuous_glow(active: bool) -> void:
	_continuous_glow = active
	if active:
		visible = texture != null
		vertical_ribbon.modulate = tint
		horizontal_ribbon.modulate = tint
	else:
		visible = _remaining > 0.0
		if _remaining <= 0.0:
			_update_dynamic_light(0.0)


func _update_dynamic_light(strength: float) -> void:
	if _shot_light == null:
		return
	var enabled := true
	if has_node("/root/GraphicsSettings"):
		enabled = get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank")
	_shot_light.light_color = Color(tint.r, tint.g, tint.b)
	_shot_light.light_energy = strength * 1.25 if enabled else 0.0


func _configure_ribbon(sprite: Sprite3D, horizontal: bool) -> void:
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.double_sided = true
	sprite.shaded = false
	sprite.transparent = true
	if horizontal:
		sprite.basis = Basis(
			Vector3(0.0, 0.0, -1.0),
			Vector3(1.0, 0.0, 0.0),
			Vector3(0.0, -1.0, 0.0)
		)
	else:
		sprite.basis = Basis(
			Vector3(0.0, 0.0, -1.0),
			Vector3(0.0, 1.0, 0.0),
			Vector3(1.0, 0.0, 0.0)
		)


func _apply_texture() -> void:
	if not is_node_ready():
		return
	for sprite: Sprite3D in [vertical_ribbon, horizontal_ribbon]:
		sprite.texture = texture
		sprite.pixel_size = pixel_size
	var length := texture.get_width() * pixel_size if texture != null else 0.0
	vertical_ribbon.position = Vector3(0.0, 0.0, -length * 0.46)
	horizontal_ribbon.position = vertical_ribbon.position


func _soft_particles_enabled() -> bool:
	if not has_node("/root/GraphicsSettings"):
		return true
	return get_node("/root/GraphicsSettings").is_enabled(&"soft_particles")
