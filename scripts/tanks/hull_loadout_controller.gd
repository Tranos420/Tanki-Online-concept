class_name HullLoadoutController
extends Node


const HULLS := {
	"wasp": {
		"label": "Wasp / Light",
		"variants": ["wasp_m0", "wasp_m1", "wasp_m2"],
		"profiles": ["res://config/tanks/wasp_light.tres", "res://config/tanks/wasp_light_m1.tres", "res://config/tanks/wasp_light_m2.tres"],
	},
	"viking": {
		"label": "Viking / Medium",
		"variants": ["viking_m0", "viking_m1", "viking_m2"],
		"profiles": ["res://config/tanks/classic_tanki.tres", "res://config/tanks/classic_tanki_m1.tres", "res://config/tanks/classic_tanki_m2.tres"],
	},
	"mammoth": {
		"label": "Mammoth / Heavy",
		"variants": ["mammoth_m0", "mammoth_m1", "mammoth_m2"],
		"profiles": ["res://config/tanks/mammoth_heavy.tres", "res://config/tanks/mammoth_heavy_m1.tres", "res://config/tanks/mammoth_heavy_m2.tres"],
	},
}
const HULL_ORDER := ["wasp", "viking", "mammoth"]

@export var visuals_path: NodePath
var hull_name: String = "viking"
var modification: int = 0

@onready var tank: TankController = get_parent() as TankController
@onready var visuals: TankVisualAssembler = get_node(visuals_path) as TankVisualAssembler


func _ready() -> void:
	set_process_unhandled_input(tank != null and tank.player_control)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_hull"):
		var next_index := (HULL_ORDER.find(hull_name) + 1) % HULL_ORDER.size()
		select_hull(HULL_ORDER[next_index])
	elif event.is_action_pressed(&"toggle_hull_modification"):
		modification = (modification + 1) % 3
		_apply_loadout()


func select_hull(value: String) -> void:
	if not HULLS.has(value) or tank == null or visuals == null:
		return
	hull_name = value
	_apply_loadout()


func _apply_loadout() -> void:
	if not HULLS.has(hull_name) or tank == null or visuals == null:
		return
	var data: Dictionary = HULLS[hull_name]
	var profiles: Array = data["profiles"]
	var profile := load(profiles[modification]) as TankHandlingProfile
	if profile == null:
		return
	var variants: Array = data["variants"]
	var variant: String = variants[modification]
	var base := "res://assets/local_generated/hulls/%s/" % variant
	if not visuals.replace_hull(
		base + "hull.glb",
		base + "details.png",
		base + "lightmap.jpg",
		base + "paint.jpg",
		"%s M%d" % [data["label"], modification],
		visuals.paint_tint
	):
		return
	tank.apply_handling_profile(profile)
