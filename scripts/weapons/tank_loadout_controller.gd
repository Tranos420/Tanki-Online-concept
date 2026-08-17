class_name TankLoadoutController
extends Node

const WEAPONS := ["smoky", "firebird", "twins", "railgun", "thunder"]

@export var visuals_path: NodePath
@export var weapon_path: NodePath

var weapon_name: String = "smoky"
var modification: int = 0

@onready var visuals: TankVisualAssembler = get_node(visuals_path) as TankVisualAssembler
@onready var weapon: HitscanWeapon = get_node(weapon_path) as HitscanWeapon


func _ready() -> void:
	var tank := get_parent() as TankController
	set_process_unhandled_input(tank != null and tank.player_control)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_weapon"):
		var next_index := (WEAPONS.find(weapon_name) + 1) % WEAPONS.size()
		select_weapon(WEAPONS[next_index])
	elif event.is_action_pressed(&"toggle_weapon_modification"):
		modification = (modification + 1) % 3
		_apply_loadout()


func select_weapon(value: String) -> void:
	if value not in WEAPONS:
		return
	weapon_name = value
	_apply_loadout()


func _apply_loadout() -> void:
	var key := "%s_m%d" % [weapon_name, modification]
	var base := "res://assets/local_generated/turrets/%s/" % key
	var profile_path := "res://config/weapons/%s.tres" % key
	if not ResourceLoader.exists(profile_path):
		push_warning("Weapon profile missing: %s" % profile_path)
		return
	var new_profile := load(profile_path) as WeaponProfile
	weapon.set_profile(new_profile)
	var turret := weapon.get_parent() as TurretController
	if turret != null and new_profile != null:
		turret.rotation_speed_degrees = new_profile.turret_rotation_speed_degrees
	visuals.replace_turret(
		base + "turret.glb",
		base + "details.png",
		base + "lightmap.jpg",
		base + "paint.jpg",
		"%s M%d" % [weapon_name.capitalize(), modification],
		visuals.paint_tint
	)
