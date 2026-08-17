class_name DebugHud
extends CanvasLayer


@export var tank_path: NodePath
@export var visuals_path: NodePath

var _debug_visible: bool = false
var _tank: TankController
var _visuals: TankVisualAssembler
var _health_label: Label
var _supply_status: SupplyStatusHud
var _refresh_remaining: float = 0.0

@onready var debug_panel: Control = get_node("DebugPanel") as Control
@onready var debug_label: Label = get_node("DebugPanel/Margin/DebugText") as Label
@onready var asset_warning: Label = get_node("AssetWarning") as Label


func _ready() -> void:
	_tank = get_node_or_null(tank_path) as TankController
	_visuals = get_node_or_null(visuals_path) as TankVisualAssembler
	_create_health_display()
	_create_supply_status()
	_set_debug_visible(false)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed(&"toggle_debug"):
		_set_debug_visible(not _debug_visible)
	_refresh_remaining -= delta
	if _refresh_remaining > 0.0:
		return
	_refresh_remaining = 0.10
	if _visuals != null:
		asset_warning.visible = not _visuals.loaded_successfully
		asset_warning.text = _visuals.status
	_update_health_display()

	if not _debug_visible or _tank == null:
		return

	var weapon := _tank.weapon
	var turret := _tank.turret_controller
	var weapon_line := "Weapon: unavailable"
	if weapon != null:
		weapon_line = "Shots: %d  Cooldown: %.2f s  Last hit: %s" % [
			weapon.shots_fired,
			weapon.cooldown_remaining,
			weapon.last_hit_name,
		]
	var turret_angle := 0.0
	if turret != null:
		turret_angle = turret.get_relative_angle_degrees()

	debug_label.text = "\n".join([
		"RECOIL ARENA / PHYSICS DEBUG",
		"FPS: %d  Physics: 60 Hz" % Engine.get_frames_per_second(),
		"Speed: %.1f km/h  Yaw: %.1f deg/s" % [
			_tank.get_speed_kph(),
			_tank.get_yaw_speed_degrees(),
		],
		"Throttle: %.2f  Steering: %.2f" % [
			_tank.last_throttle,
			_tank.last_steering,
		],
		"Tracks L/R: %.2f / %.2f" % [
			_tank.last_tracks.x,
			_tank.last_tracks.y,
		],
		"Grounded: %s  Contacts: %d" % [
			str(_tank.last_grounded),
			_tank.last_contact_count,
		],
		"Position: (%.1f, %.1f, %.1f)" % [
			_tank.global_position.x,
			_tank.global_position.y,
			_tank.global_position.z,
		],
		"Turret: %.1f deg" % turret_angle,
		weapon_line,
		"Models: %s" % (_visuals.status if _visuals != null else "unknown"),
	])


func _create_health_display() -> void:
	_health_label = Label.new()
	_health_label.name = "PlayerHealth"
	_health_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_health_label.position = Vector2(24, -72)
	_health_label.size = Vector2(320, 44)
	_health_label.add_theme_font_size_override("font_size", 24)
	_health_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.52))
	_health_label.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.02, 0.95))
	_health_label.add_theme_constant_override("outline_size", 7)
	add_child(_health_label)


func _update_health_display() -> void:
	if _health_label == null or _tank == null or _tank.handling == null:
		return
	var maximum := _tank.handling.maximum_health
	var ratio := _tank.current_health / maxf(maximum, 1.0)
	_health_label.text = "HP  %d / %d" % [roundi(_tank.current_health), roundi(maximum)]
	_health_label.modulate = Color(1.0, 0.30, 0.22) if ratio < 0.25 else Color.WHITE


func _create_supply_status() -> void:
	if _tank == null:
		return
	_supply_status = SupplyStatusHud.new()
	add_child(_supply_status)
	_supply_status.configure(_tank)


func _set_debug_visible(value: bool) -> void:
	_debug_visible = value
	debug_panel.visible = value
	for node: Node in get_tree().get_nodes_in_group(&"debug_visuals"):
		if node is Node3D:
			(node as Node3D).visible = value
