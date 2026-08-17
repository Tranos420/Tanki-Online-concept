class_name PowerupSpawner
extends Node3D

signal gold_box_alert(position_value: Vector3)

@export_range(2.0, 30.0, 0.5) var minimum_interval: float = 7.0
@export_range(2.0, 30.0, 0.5) var maximum_interval: float = 11.0
@export_range(1, 12, 1) var maximum_active: int = 5

var enabled: bool = false
var spawn_center: Vector3 = Vector3.ZERO
var spawn_extents: Vector2 = Vector2(24.0, 70.0)
var spawn_points: Array[Vector3] = []
var _timer: float = 2.0


func _process(delta: float) -> void:
	if not enabled:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = randf_range(minimum_interval, maximum_interval)
	if _get_active_pickup_count() >= maximum_active:
		return
	_spawn_random_powerup()


func start(center: Vector3, extents: Vector2) -> void:
	spawn_center = center
	spawn_extents = extents
	enabled = true
	_timer = 1.5


func set_spawn_points(points: Array[Vector3]) -> void:
	spawn_points = points.duplicate()


func stop() -> void:
	enabled = false
	spawn_points.clear()
	for child: Node in get_children():
		child.queue_free()


func spawn_now(kind: String = "") -> PowerupPickup:
	var position_value := Vector3.ZERO
	if not spawn_points.is_empty():
		position_value = spawn_points.pick_random() + Vector3.UP * 9.5
	else:
		position_value = spawn_center + Vector3(
			randf_range(-spawn_extents.x, spawn_extents.x),
			9.5,
			randf_range(-spawn_extents.y, spawn_extents.y)
		)
	var selected_kind := kind
	if selected_kind.is_empty():
		selected_kind = (
			"gold_box"
			if randf() < 0.01
			else ["double_damage", "double_armor", "speed_boost", "repair_kit"].pick_random()
		)
	return spawn_at(
		selected_kind,
		position_value
	)


func spawn_at(kind: String, position_value: Vector3) -> PowerupPickup:
	var zone := PowerupDropZone.new()
	zone.name = "%sDropZone" % kind.to_pascal_case()
	zone.configure(kind)
	zone.position = Vector3(position_value.x, 0.0, position_value.z)
	add_child(zone)
	var pickup := PowerupPickup.new()
	pickup.kind = kind
	pickup.position = position_value
	pickup.ground_height = 1.15
	pickup.set_drop_zone(zone)
	add_child(pickup)
	if kind == "gold_box":
		gold_box_alert.emit(position_value)
	return pickup


func _spawn_random_powerup() -> void:
	spawn_now()


func _get_active_pickup_count() -> int:
	var count := 0
	for child: Node in get_children():
		if child is PowerupPickup and not (child as PowerupPickup)._collected:
			count += 1
	return count
