class_name SupplyStatusHud
extends Control


const GLYPHS := {
	"double_damage": "⚡",
	"double_armor": "◆",
	"speed_boost": "»",
	"repair_kit": "+",
}
const DURATIONS := {
	"double_damage": 20.0,
	"double_armor": 20.0,
	"speed_boost": 20.0,
	"repair_kit": 7.0,
}
const COLORS := {
	"double_damage": Color(1.0, 0.25, 0.10),
	"double_armor": Color(0.22, 0.68, 1.0),
	"speed_boost": Color(0.22, 1.0, 0.48),
	"repair_kit": Color(1.0, 0.78, 0.18),
}

var tank: TankController
var _slots: Dictionary = {}
var _slot_row: HBoxContainer
var _refresh_remaining: float = 0.0


func configure(target: TankController) -> void:
	tank = target
	name = "SupplyStatus"
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM, true)
	offset_left = -132.0
	offset_top = -104.0
	offset_right = 132.0
	offset_bottom = -42.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 40
	visible = false
	_slot_row = HBoxContainer.new()
	_slot_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_row.add_theme_constant_override("separation", 8)
	add_child(_slot_row)
	for kind: String in GLYPHS.keys():
		_create_slot(kind)
	if not tank.powerup_changed.is_connected(_on_powerup_changed):
		tank.powerup_changed.connect(_on_powerup_changed)
	_refresh()


func _process(delta: float) -> void:
	if tank == null:
		return
	_refresh_remaining -= delta
	if _refresh_remaining > 0.0:
		return
	_refresh_remaining = 0.08
	_refresh()


func _refresh() -> void:
	if tank == null:
		visible = false
		return
	var active := tank.get_active_powerups()
	var active_count := 0
	for kind: String in _slots.keys():
		var slot := _slots[kind] as Control
		var progress := slot.get_node("Duration") as ProgressBar
		var is_active := active.has(kind) and float(active[kind]) > 0.0
		slot.visible = is_active
		if is_active:
			active_count += 1
			progress.max_value = float(DURATIONS[kind])
			progress.value = float(active[kind])
	visible = active_count > 0


func _on_powerup_changed(_kind: String, _seconds_remaining: float) -> void:
	_refresh_remaining = 0.0
	_refresh()


func _create_slot(kind: String) -> void:
	var slot := PanelContainer.new()
	slot.name = kind
	slot.custom_minimum_size = Vector2(54, 58)
	slot.visible = false
	var color: Color = COLORS[kind]
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color(color.r * 0.10, color.g * 0.10, color.b * 0.10, 0.90)
	badge.border_color = Color(color.r, color.g, color.b, 0.95)
	badge.set_border_width_all(2)
	badge.set_corner_radius_all(18)
	badge.set_content_margin_all(4.0)
	slot.add_theme_stylebox_override("panel", badge)
	var glyph := Label.new()
	glyph.name = "Glyph"
	glyph.text = GLYPHS[kind]
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.offset_bottom = -5.0
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.add_theme_font_size_override("font_size", 32)
	glyph.add_theme_color_override("font_color", color)
	glyph.add_theme_color_override("font_outline_color", Color(0.01, 0.01, 0.01, 0.92))
	glyph.add_theme_constant_override("outline_size", 5)
	slot.add_child(glyph)
	var progress := ProgressBar.new()
	progress.name = "Duration"
	progress.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	progress.offset_left = 7.0
	progress.offset_top = -8.0
	progress.offset_right = -7.0
	progress.offset_bottom = -4.0
	progress.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(2)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.01, 0.02, 0.025, 0.78)
	background.set_corner_radius_all(2)
	progress.add_theme_stylebox_override("fill", fill)
	progress.add_theme_stylebox_override("background", background)
	slot.add_child(progress)
	_slot_row.add_child(slot)
	_slots[kind] = slot
