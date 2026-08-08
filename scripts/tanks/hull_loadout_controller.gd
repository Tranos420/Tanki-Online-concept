class_name HullLoadoutController
extends Node


const HULLS := {
	"wasp": {
		"label": "Wasp / Light",
		"variant": "wasp_m0",
		"profile": "res://config/tanks/wasp_light.tres",
	},
	"viking": {
		"label": "Viking / Medium",
		"variant": "viking_m0",
		"profile": "res://config/tanks/classic_tanki.tres",
	},
	"mammoth": {
		"label": "Mammoth / Heavy",
		"variant": "mammoth_m0",
		"profile": "res://config/tanks/mammoth_heavy.tres",
	},
}
const HULL_ORDER := ["wasp", "viking", "mammoth"]

@export var visuals_path: NodePath
var hull_name: String = "viking"

@onready var tank: TankController = get_parent() as TankController
@onready var visuals: TankVisualAssembler = get_node(visuals_path) as TankVisualAssembler


func _ready() -> void:
	set_process_unhandled_input(tank != null and tank.player_control)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_hull"):
		var next_index := (HULL_ORDER.find(hull_name) + 1) % HULL_ORDER.size()
		select_hull(HULL_ORDER[next_index])


func select_hull(value: String) -> void:
	if not HULLS.has(value) or tank == null or visuals == null:
		return
	var data: Dictionary = HULLS[value]
	var profile := load(data["profile"]) as TankHandlingProfile
	if profile == null:
		return
	var variant: String = data["variant"]
	var base := "res://assets/local_generated/hulls/%s/" % variant
	if not visuals.replace_hull(
		base + "hull.glb",
		base + "details.png",
		base + "lightmap.jpg",
		base + "paint.jpg",
		data["label"]
	):
		return
	hull_name = value
	tank.apply_handling_profile(profile)
