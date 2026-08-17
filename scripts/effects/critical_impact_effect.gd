extends Node3D


const ARC_COUNT := 5
const SEGMENTS_PER_ARC := 5

var _elapsed: float = 0.0
var _refresh_remaining: float = 0.0
var _material: StandardMaterial3D
var _segments: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _random := RandomNumberGenerator.new()


func configure() -> void:
	_random.seed = get_instance_id() * 7919
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = Color(0.72, 0.92, 1.0)
	_material.emission_enabled = true
	_material.emission = Color(0.34, 0.76, 1.0)
	_material.emission_energy_multiplier = 5.4
	_light = OmniLight3D.new()
	_light.light_color = Color(0.40, 0.76, 1.0)
	_light.light_energy = 3.2
	_light.omni_range = 5.8
	_light.shadow_enabled = false
	add_child(_light)
	_light.add_to_group(&"dynamic_weapon_lights")
	_rebuild_arcs()


func _process(delta: float) -> void:
	_elapsed += delta
	_refresh_remaining -= delta
	if _refresh_remaining <= 0.0:
		_refresh_remaining = 0.055
		_rebuild_arcs()
	var life := clampf(1.0 - _elapsed / 0.52, 0.0, 1.0)
	if _light != null:
		_light.light_energy = 3.2 * life
	if _material != null:
		_material.emission_energy_multiplier = 1.4 + 4.0 * life
	if _elapsed >= 0.52:
		queue_free()


func _rebuild_arcs() -> void:
	for segment: MeshInstance3D in _segments:
		if is_instance_valid(segment):
			segment.queue_free()
	_segments.clear()
	for arc_index in ARC_COUNT:
		var angle := TAU * float(arc_index) / float(ARC_COUNT) + _random.randf_range(-0.42, 0.42)
		var direction := Vector3(cos(angle), _random.randf_range(-0.22, 0.58), sin(angle)).normalized()
		var previous := Vector3.ZERO
		for segment_index in SEGMENTS_PER_ARC:
			var distance := 0.34 + float(segment_index) * 0.30
			var next := direction * distance + Vector3(
				_random.randf_range(-0.17, 0.17),
				_random.randf_range(-0.15, 0.15),
				_random.randf_range(-0.17, 0.17)
			)
			_add_arc_segment(previous, next, 0.020 if segment_index < 2 else 0.014)
			previous = next


func _add_arc_segment(start: Vector3, finish: Vector3, radius: float) -> void:
	var direction := finish - start
	if direction.length_squared() < 0.0001:
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = direction.length()
	mesh.radial_segments = 5
	mesh.material = _material
	var segment := MeshInstance3D.new()
	segment.mesh = mesh
	segment.position = (start + finish) * 0.5
	segment.quaternion = Quaternion(Vector3.UP, direction.normalized())
	add_child(segment)
	_segments.append(segment)
