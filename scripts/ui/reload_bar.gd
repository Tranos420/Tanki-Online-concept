class_name ReloadBar
extends PanelContainer


@export var weapon_path: NodePath
@onready var weapon: HitscanWeapon = get_node_or_null(weapon_path) as HitscanWeapon
@onready var bar: ProgressBar = get_node("Bar") as ProgressBar


func _process(_delta: float) -> void:
	if weapon == null or weapon.profile == null:
		visible = false
		return
	visible = true
	bar.value = weapon.get_reload_progress() * 100.0
