extends Node


signal setting_changed(setting: StringName, enabled: bool)

const CONFIG_PATH := "user://graphics_settings.cfg"
const SECTION := "graphics"
const DEFAULTS: Dictionary = {
	&"automatic_graphics_quality": false,
	&"dynamic_shadows": true,
	&"dynamic_lighting": true,
	&"light_from_tank": true,
	&"shadow_under_tank": true,
	&"soft_particles": true,
	&"alternate_paint_blending": false,
	&"deep_shadows": false,
	&"fog": false,
	&"antialiasing": true,
}

var _values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return
	for setting: StringName in DEFAULTS:
		_values[setting] = bool(config.get_value(
			SECTION,
			String(setting),
			DEFAULTS[setting]
		))


func is_enabled(setting: StringName) -> bool:
	return bool(_values.get(setting, DEFAULTS.get(setting, false)))


func set_enabled(setting: StringName, enabled: bool, save: bool = true) -> void:
	if not DEFAULTS.has(setting):
		push_warning("Unknown graphics setting: %s" % String(setting))
		return
	if is_enabled(setting) == enabled:
		return
	_values[setting] = enabled
	setting_changed.emit(setting, enabled)
	if save:
		_save()


func apply_automatic_preset(high_quality: bool) -> void:
	var preset := {
		&"dynamic_shadows": high_quality,
		&"dynamic_lighting": true,
		&"light_from_tank": true,
		&"shadow_under_tank": true,
		&"soft_particles": high_quality,
		&"alternate_paint_blending": high_quality,
		&"deep_shadows": high_quality,
		&"fog": high_quality,
		&"antialiasing": high_quality,
	}
	for setting: StringName in preset:
		set_enabled(setting, bool(preset[setting]), false)
	_save()


func get_settings() -> Dictionary:
	return _values.duplicate()


func _save() -> void:
	var config := ConfigFile.new()
	for setting: StringName in _values:
		config.set_value(SECTION, String(setting), _values[setting])
	var error := config.save(CONFIG_PATH)
	if error != OK:
		push_warning("Could not save graphics settings: %s" % error_string(error))
