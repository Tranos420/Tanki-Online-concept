class_name SupplyStatusHud
extends HBoxContainer


const ICONS := {
	"double_damage": "res://assets/local_generated/powerups/icons/double_damage.webp",
	"double_armor": "res://assets/local_generated/powerups/icons/double_armor.webp",
	"speed_boost": "res://assets/local_generated/powerups/icons/speed_boost.webp",
	"repair_kit": "res://assets/local_generated/powerups/icons/repair_kit.webp",
}
const LABELS := {
	"double_damage": "2× DAMAGE",
	"double_armor": "2× ARMOR",
	"speed_boost": "+20% SPEED",
	"repair_kit": "REPAIR",
}

var tank: TankController
var _slots: Dictionary = {}


func configure(target: TankController) -> void:
	tank = target
	name = "SupplyStatus"
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	position = Vector2(-244, -96)
	size = Vector2(488, 62)
	add_theme_constant_override("separation", 8)
	for kind: String in ICONS.keys():
		_create_slot(kind)


func _process(_delta: float) -> void:
	if tank == null:
		return
	var active := tank.get_active_powerups()
	for kind: String in _slots.keys():
		var slot := _slots[kind] as Control
		slot.visible = active.has(kind) and float(active[kind]) > 0.0
		if not slot.visible:
			continue
		var timer := slot.get_node("Timer") as Label
		timer.text = "%s  %.1fs" % [LABELS[kind], float(active[kind])]


func _create_slot(kind: String) -> void:
	var slot := VBoxContainer.new()
	slot.name = kind
	slot.custom_minimum_size = Vector2(116, 58)
	slot.visible = false
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(38, 38)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var path: String = ICONS[kind]
	if ResourceLoader.exists(path):
		icon.texture = load(path) as Texture2D
	var timer := Label.new()
	timer.name = "Timer"
	timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer.add_theme_font_size_override("font_size", 12)
	timer.add_theme_color_override("font_color", Color(0.90, 1.0, 0.96))
	timer.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.025, 0.95))
	timer.add_theme_constant_override("outline_size", 5)
	slot.add_child(icon)
	slot.add_child(timer)
	add_child(slot)
	_slots[kind] = slot
