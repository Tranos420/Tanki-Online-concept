extends Node


const KEY_BINDINGS: Dictionary = {
	&"move_forward": [KEY_W, KEY_UP],
	&"move_backward": [KEY_S, KEY_DOWN],
	&"turn_left": [KEY_A, KEY_LEFT],
	&"turn_right": [KEY_D, KEY_RIGHT],
	&"turret_left": [KEY_Z],
	&"turret_right": [KEY_X],
	&"center_turret": [KEY_C],
	&"fire": [KEY_SPACE],
	&"reset_tank": [KEY_R],
	&"toggle_debug": [KEY_F3],
	&"toggle_graphics": [KEY_F2],
	&"camera_down": [KEY_Q],
	&"camera_up": [KEY_E],
	&"cycle_weapon": [KEY_T],
	&"cycle_hull": [KEY_H],
	&"cycle_paint": [KEY_P],
	&"toggle_weapon_modification": [KEY_V],
	&"toggle_hull_modification": [KEY_B],
	&"cycle_test_map": [KEY_M],
	&"cycle_game_mode": [KEY_G],
	&"cycle_ally_order": [KEY_J],
	&"show_scoreboard": [KEY_TAB],
	&"drop_flag": [KEY_F],
}


func _enter_tree() -> void:
	for action: StringName in KEY_BINDINGS:
		_ensure_action(action, KEY_BINDINGS[action])


func _ensure_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)

	for key_code: Key in keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key_code
		if not InputMap.action_has_event(action, key_event):
			InputMap.action_add_event(action, key_event)
