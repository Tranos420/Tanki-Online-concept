extends Node


signal volume_changed(channel: StringName, linear_value: float)

const CONFIG_PATH := "user://audio_settings.cfg"
const SECTION := "audio"
const CHANNEL_BUSES: Dictionary = {
	&"master": &"Master",
	&"music": &"Music",
	&"effects": &"SFX",
	&"engine": &"Engine",
	&"voice": &"Voice",
}
const DEFAULTS: Dictionary = {
	# M16 is deliberately louder than M15. The UI exposes up to 125%.
	&"master": 1.08,
	&"music": 0.80,
	&"effects": 1.20,
	&"engine": 1.05,
	&"voice": 1.15,
}

var _values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) == OK:
		for channel: StringName in DEFAULTS:
			_values[channel] = clampf(float(config.get_value(
				SECTION, String(channel), DEFAULTS[channel]
			)), 0.0, 1.25)
	_apply_all()


func get_volume(channel: StringName) -> float:
	return float(_values.get(channel, DEFAULTS.get(channel, 1.0)))


func set_volume(channel: StringName, linear_value: float, save: bool = true) -> void:
	if not CHANNEL_BUSES.has(channel):
		push_warning("Unknown audio channel: %s" % String(channel))
		return
	var clamped := clampf(linear_value, 0.0, 1.25)
	_values[channel] = clamped
	_apply_channel(channel)
	volume_changed.emit(channel, clamped)
	if save:
		_save()


func reset_to_loud_defaults() -> void:
	for channel: StringName in DEFAULTS:
		set_volume(channel, float(DEFAULTS[channel]), false)
	_save()


func _apply_all() -> void:
	for channel: StringName in CHANNEL_BUSES:
		_apply_channel(channel)


func _apply_channel(channel: StringName) -> void:
	var bus_name: StringName = CHANNEL_BUSES[channel]
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	var linear_value := get_volume(channel)
	AudioServer.set_bus_mute(bus_index, linear_value <= 0.001)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(linear_value, 0.001)))


func _save() -> void:
	var config := ConfigFile.new()
	for channel: StringName in _values:
		config.set_value(SECTION, String(channel), _values[channel])
	var error := config.save(CONFIG_PATH)
	if error != OK:
		push_warning("Could not save audio settings: %s" % error_string(error))
