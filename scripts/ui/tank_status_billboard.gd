class_name TankStatusBillboard
extends Label3D


const SUPPLY_GLYPHS := {
	"double_damage": "⚡",
	"double_armor": "◆",
	"speed_boost": "»",
	"repair_kit": "+",
}
const SUPPLY_COLORS := {
	"double_damage": Color(1.0, 0.25, 0.10),
	"double_armor": Color(0.22, 0.68, 1.0),
	"speed_boost": Color(0.22, 1.0, 0.48),
	"repair_kit": Color(1.0, 0.78, 0.18),
}

var tank: TankController
var _refresh_remaining: float = 0.0
var _supply_icons: Dictionary = {}


func configure(target: TankController) -> void:
	tank = target
	font_size = 38
	outline_size = 8
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	position = Vector3(0, 3.25, 0)
	_create_supply_icons()
	_update_text()


func _process(delta: float) -> void:
	_refresh_remaining -= delta
	if _refresh_remaining <= 0.0:
		_refresh_remaining = 0.10
		_update_text()


func _create_supply_icons() -> void:
	var index := 0
	for kind: String in SUPPLY_GLYPHS.keys():
		var icon := Label3D.new()
		icon.name = "Supply_%s" % kind
		icon.text = SUPPLY_GLYPHS[kind]
		icon.font_size = 54
		icon.outline_size = 10
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = true
		icon.modulate = SUPPLY_COLORS[kind]
		icon.position = Vector3((float(index) - 1.5) * 0.52, 1.04, 0.0)
		icon.visible = false
		add_child(icon)
		_supply_icons[kind] = icon
		index += 1


func _update_text() -> void:
	if tank == null:
		return
	var ratio := tank.current_health / maxf(tank.handling.maximum_health, 1.0)
	text = "%s  %d%%" % [tank.combat_name, roundi(ratio * 100.0)]
	if tank.spawn_protection_remaining > 0.0:
		text += "\nGHOST"
	var active := tank.get_active_powerups()
	var visible_icon_index := 0
	for kind: String in SUPPLY_GLYPHS.keys():
		var icon := _supply_icons[kind] as Label3D
		var is_active := active.has(kind) and float(active[kind]) > 0.0
		icon.visible = is_active and tank.visible and tank.is_alive
		if is_active:
			icon.position.x = (float(visible_icon_index) - (float(active.size()) - 1.0) * 0.5) * 0.56
			visible_icon_index += 1
	modulate = Color(0.35, 1.0, 0.52) if tank.team_id == 1 else Color(1.0, 0.32, 0.24)
	visible = tank.visible and tank.is_alive
