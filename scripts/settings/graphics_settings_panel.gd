class_name GraphicsSettingsPanel
extends PanelContainer


const BUTTON_SETTINGS: Dictionary = {
	"Columns/Left/AutomaticGraphicsQuality": &"automatic_graphics_quality",
	"Columns/Left/DynamicShadows": &"dynamic_shadows",
	"Columns/Left/DynamicLighting": &"dynamic_lighting",
	"Columns/Left/LightFromTank": &"light_from_tank",
	"Columns/Left/ShadowUnderTank": &"shadow_under_tank",
	"Columns/Left/SoftParticles": &"soft_particles",
	"Columns/Right/AlternatePaintBlending": &"alternate_paint_blending",
	"Columns/Right/DeepShadows": &"deep_shadows",
	"Columns/Right/Fog": &"fog",
	"Columns/Right/Antialiasing": &"antialiasing",
}

var _buttons: Dictionary = {}
var _audio_sliders: Dictionary = {}
var _audio_labels: Dictionary = {}


func _ready() -> void:
	for path: String in BUTTON_SETTINGS:
		var button := get_node(path) as CheckBox
		var setting: StringName = BUTTON_SETTINGS[path]
		_buttons[setting] = button
		button.set_pressed_no_signal(GraphicsSettings.is_enabled(setting))
		button.toggled.connect(_on_button_toggled.bind(setting))
	_create_audio_controls()
	GraphicsSettings.setting_changed.connect(_on_setting_changed)
	AudioSettings.volume_changed.connect(_on_audio_setting_changed)
	visible = false


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"toggle_graphics"):
		visible = not visible
		if visible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_button_toggled(enabled: bool, setting: StringName) -> void:
	GraphicsSettings.set_enabled(setting, enabled)


func _on_setting_changed(setting: StringName, enabled: bool) -> void:
	var button := _buttons.get(setting) as CheckBox
	if button != null:
		button.set_pressed_no_signal(enabled)


func _create_audio_controls() -> void:
	var parent := get_node("Columns/Right") as VBoxContainer
	var separator := HSeparator.new()
	parent.add_child(separator)
	var title := Label.new()
	title.text = "SOUND SETTINGS"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62))
	parent.add_child(title)
	for channel_name in ["Master", "Music", "Effects", "Engine", "Voice"]:
		var channel := StringName(channel_name.to_lower())
		var row := HBoxContainer.new()
		row.name = "%sVolume" % channel_name
		var label := Label.new()
		label.text = channel_name
		label.custom_minimum_size.x = 78.0
		row.add_child(label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 125.0
		slider.step = 1.0
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.set_value_no_signal(AudioSettings.get_volume(channel) * 100.0)
		slider.value_changed.connect(_on_audio_value_changed.bind(channel))
		row.add_child(slider)
		var value_label := Label.new()
		value_label.custom_minimum_size.x = 48.0
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)
		parent.add_child(row)
		_audio_sliders[channel] = slider
		_audio_labels[channel] = value_label
		_update_audio_label(channel, slider.value)
	var reset_button := Button.new()
	reset_button.text = "Reset loud defaults"
	reset_button.pressed.connect(AudioSettings.reset_to_loud_defaults)
	parent.add_child(reset_button)


func _on_audio_value_changed(percent: float, channel: StringName) -> void:
	AudioSettings.set_volume(channel, percent / 100.0)
	_update_audio_label(channel, percent)


func _on_audio_setting_changed(channel: StringName, linear_value: float) -> void:
	var slider := _audio_sliders.get(channel) as HSlider
	if slider != null:
		slider.set_value_no_signal(linear_value * 100.0)
	_update_audio_label(channel, linear_value * 100.0)


func _update_audio_label(channel: StringName, percent: float) -> void:
	var value_label := _audio_labels.get(channel) as Label
	if value_label != null:
		value_label.text = "%d%%" % roundi(percent)
