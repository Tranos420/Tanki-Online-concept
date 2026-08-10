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


func _ready() -> void:
	for path: String in BUTTON_SETTINGS:
		var button := get_node(path) as CheckBox
		var setting: StringName = BUTTON_SETTINGS[path]
		_buttons[setting] = button
		button.set_pressed_no_signal(GraphicsSettings.is_enabled(setting))
		button.toggled.connect(_on_button_toggled.bind(setting))
	GraphicsSettings.setting_changed.connect(_on_setting_changed)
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
