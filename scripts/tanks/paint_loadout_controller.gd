class_name PaintLoadoutController
extends Node


const PAINT_PATHS: Array[String] = [
	"res://config/paints/forest.tres",
	"res://config/paints/arctic.tres",
	"res://config/paints/ember.tres",
	"res://config/paints/amethyst.tres",
	"res://config/paints/graphite.tres",
]

@export var visuals_path: NodePath
var paint_index: int = 0
var current_profile: TankPaintProfile

@onready var tank: TankController = get_parent() as TankController
@onready var visuals: TankVisualAssembler = get_node_or_null(
	visuals_path
) as TankVisualAssembler


func _ready() -> void:
	set_process_unhandled_input(tank != null and tank.player_control)
	select_paint(paint_index)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cycle_paint"):
		select_paint(paint_index + 1)


func select_paint(index: int) -> void:
	if PAINT_PATHS.is_empty() or tank == null:
		return
	paint_index = posmod(index, PAINT_PATHS.size())
	current_profile = load(PAINT_PATHS[paint_index]) as TankPaintProfile
	if current_profile == null:
		push_warning("Paint profile missing: %s" % PAINT_PATHS[paint_index])
		return
	tank.paint_profile = current_profile
	if visuals != null:
		visuals.set_paint_tint(current_profile.tint)


func select_paint_by_id(paint_id: String) -> void:
	for index in PAINT_PATHS.size():
		var candidate := load(PAINT_PATHS[index]) as TankPaintProfile
		if candidate != null and candidate.paint_id == paint_id:
			select_paint(index)
			return


func get_display_name() -> String:
	return current_profile.display_name if current_profile != null else "No paint"
