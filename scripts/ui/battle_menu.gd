class_name BattleMenu
extends Control

signal launch_requested(mode_id: String, map_id: String, target_value: int)

const CATEGORIES := ["NORMAL", "TESTING", "OFFLINE"]
const MODE_DATA := {
	0: [
		{
			"id": "deathmatch", "name": "Deathmatch",
			"maps": [["steelworks", "Steelworks Fortress"], ["parkour", "Parkour Ridge"]],
			"target": "KILL LIMIT", "minimum": 3, "maximum": 50, "step": 1, "default": 12,
		},
		{
			"id": "ctf", "name": "Capture the Flag",
			"maps": [["twin_bridges", "Twin Bridges Citadel"]],
			"target": "FLAG LIMIT", "minimum": 1, "maximum": 15, "step": 1, "default": 5,
		},
		{
			"id": "control_points", "name": "Control Points",
			"maps": [["triad_foundry", "Triad Foundry"]],
			"target": "POINT LIMIT", "minimum": 100, "maximum": 2000, "step": 50, "default": 750,
		},
	],
	1: [
		{
			"id": "test_tracks", "name": "Handling & Physics Testing",
			"maps": [
				["straight", "Straight Course — acceleration & pushing"],
				["circuit", "Circuit — steering & drift"],
				["obstacles", "Obstacle Course — ramps & recovery"],
				["parkour_test", "Parkour Ridge — landing momentum"],
			],
			"target": "", "minimum": 0, "maximum": 0, "step": 1, "default": 0,
		},
	],
	2: [
		{
			"id": "convoy", "name": "Reactor Breakout — Convoy Ambush",
			"maps": [["reactor_canyon", "Reactor Canyon — Extended"]],
			"target": "", "minimum": 0, "maximum": 0, "step": 1, "default": 0,
		},
		{
			"id": "green_sector", "name": "Green Sector — Lost Signal",
			"maps": [["green_sector", "Green Sector Forest & Castle"]],
			"target": "", "minimum": 0, "maximum": 0, "step": 1, "default": 0,
		},
	],
}

var _category: OptionButton
var _mode: OptionButton
var _map: OptionButton
var _target_row: HBoxContainer
var _target_label: Label
var _target: SpinBox
var _visible_modes: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 120
	_build_interface()
	_select_category(0)
	visible = false


func toggle_menu() -> void:
	visible = not visible
	if visible:
		_category.grab_focus()


func show_menu() -> void:
	visible = true
	_category.grab_focus()


func _build_interface() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.014, 0.018, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-350, -290)
	panel.size = Vector2(700, 580)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.042, 0.048, 0.98)
	style.border_color = Color(0.22, 0.95, 0.56, 0.92)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	margin.add_child(content)
	var title := Label.new()
	title.text = "RECOIL ARENA • BATTLE SELECT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.42, 1.0, 0.68))
	content.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Choose category, mode, map and match length"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color(0.68, 0.78, 0.80))
	content.add_child(subtitle)
	_category = _add_selector(content, "CATEGORY")
	for item: String in CATEGORIES:
		_category.add_item(item)
	_category.item_selected.connect(_select_category)
	_mode = _add_selector(content, "MODE")
	_mode.item_selected.connect(_select_mode)
	_map = _add_selector(content, "MAP")
	_target_row = HBoxContainer.new()
	_target_row.add_theme_constant_override("separation", 14)
	content.add_child(_target_row)
	_target_label = Label.new()
	_target_label.custom_minimum_size.x = 190.0
	_target_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_target_label.add_theme_font_size_override("font_size", 18)
	_target_row.add_child(_target_label)
	_target = SpinBox.new()
	_target.custom_minimum_size = Vector2(300, 48)
	_target.allow_greater = false
	_target.allow_lesser = false
	_target_row.add_child(_target)
	var hint := Label.new()
	hint.text = "G opens/closes this menu • match settings apply before spawn"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.50, 0.68, 0.64))
	content.add_child(hint)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	content.add_child(buttons)
	var close_button := Button.new()
	close_button.text = "RETURN"
	close_button.custom_minimum_size = Vector2(180, 54)
	close_button.pressed.connect(func() -> void: visible = false)
	buttons.add_child(close_button)
	var launch := Button.new()
	launch.text = "START BATTLE"
	launch.custom_minimum_size = Vector2(260, 54)
	launch.add_theme_font_size_override("font_size", 20)
	launch.pressed.connect(_launch)
	buttons.add_child(launch)


func _add_selector(parent: VBoxContainer, label_text: String) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 190.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	row.add_child(label)
	var selector := OptionButton.new()
	selector.custom_minimum_size = Vector2(420, 48)
	row.add_child(selector)
	return selector


func _select_category(index: int) -> void:
	_visible_modes = MODE_DATA.get(index, [])
	_mode.clear()
	for data: Dictionary in _visible_modes:
		_mode.add_item(String(data["name"]))
	_mode.select(0)
	_select_mode(0)


func _select_mode(index: int) -> void:
	if index < 0 or index >= _visible_modes.size():
		return
	var data: Dictionary = _visible_modes[index]
	_map.clear()
	for map_data: Array in data["maps"]:
		_map.add_item(String(map_data[1]))
	var target_name := String(data["target"])
	_target_row.visible = not target_name.is_empty()
	if _target_row.visible:
		_target_label.text = target_name
		_target.min_value = float(data["minimum"])
		_target.max_value = float(data["maximum"])
		_target.step = float(data["step"])
		_target.value = float(data["default"])


func _launch() -> void:
	if _mode.selected < 0 or _mode.selected >= _visible_modes.size():
		return
	var data: Dictionary = _visible_modes[_mode.selected]
	var maps: Array = data["maps"]
	var map_id := String(maps[_map.selected][0])
	launch_requested.emit(String(data["id"]), map_id, roundi(_target.value))
	visible = false
