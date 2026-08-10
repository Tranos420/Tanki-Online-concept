class_name TankStatusBillboard
extends Label3D

var tank: TankController


func configure(target: TankController) -> void:
	tank = target
	font_size = 38
	outline_size = 8
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	position = Vector3(0, 3.25, 0)
	_update_text()


func _process(_delta: float) -> void:
	_update_text()


func _update_text() -> void:
	if tank == null:
		return
	var ratio := tank.current_health / maxf(tank.handling.maximum_health, 1.0)
	text = "%s  %d%%" % [tank.combat_name, roundi(ratio * 100.0)]
	modulate = Color(0.35, 1.0, 0.52) if tank.team_id == 1 else Color(1.0, 0.32, 0.24)
	visible = tank.visible and tank.is_alive
