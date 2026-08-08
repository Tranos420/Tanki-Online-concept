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

@onready var vertical_ribbon: Sprite3D = get_node("VerticalRibbon") as Sprite3D
@onready var horizontal_ribbon: Sprite3D = get_node("HorizontalRibbon") as Sprite3D


func _ready() -> void:
	visible = false
	_configure_ribbon(vertical_ribbon, false)
	_configure_ribbon(horizontal_ribbon, true)
	_apply_texture()


func _process(delta: float) -> void:
	if _remaining <= 0.0:
		return

	_remaining = maxf(_remaining - delta, 0.0)
	var life_ratio := _remaining / duration
	var alpha := life_ratio if _soft_particles_enabled() else 1.0
	vertical_ribbon.modulate.a = alpha
	horizontal_ribbon.modulate.a = alpha
	var pulse := 0.82 + sin((1.0 - life_ratio) * PI) * 0.35
	scale = Vector3.ONE * pulse
	if is_zero_approx(_remaining):
		visible = false


func play_flash() -> void:
	_remaining = duration
	vertical_ribbon.modulate = tint
	horizontal_ribbon.modulate = tint
	scale = Vector3.ONE * 0.82
	visible = true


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
