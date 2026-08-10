class_name TankDamageHitbox
extends Area3D

@export var tank_path: NodePath
@export_enum("hull", "turret") var zone: String = "hull"

@onready var tank: TankController = get_node_or_null(tank_path) as TankController


func apply_damage(amount: float, attacker: TankController = null) -> void:
	if tank != null:
		tank.apply_damage(amount, attacker, zone)


func get_tank_body() -> TankController:
	return tank


func get_aim_point() -> Vector3:
	if tank == null:
		return global_position
	return tank.get_turret_aim_point() if zone == "turret" else tank.get_aim_point()
