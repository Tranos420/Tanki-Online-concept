class_name TankPaintProfile
extends Resource


@export var paint_id: String = "forest"
@export var display_name: String = "Forest"
@export var tint: Color = Color.WHITE
@export var turret_protections: Dictionary = {}


func get_protection(turret_id: String) -> float:
	return clampf(float(turret_protections.get(turret_id, 0.0)), 0.0, 0.15)


func get_protection_summary() -> String:
	var entries: Array[String] = []
	for turret_id: Variant in turret_protections:
		entries.append(
			"%s %d%%" % [
				String(turret_id).capitalize(),
				roundi(get_protection(String(turret_id)) * 100.0),
			]
		)
	entries.sort()
	return ", ".join(entries)
