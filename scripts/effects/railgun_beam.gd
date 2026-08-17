class_name RailgunBeam
extends Node3D


@export_range(0.05, 4.0, 0.01) var duration: float = 2.5

var _elapsed: float = 0.0
var _core_sprites: Array[Sprite3D] = []
var _core_base_scales: Array[Vector3] = []
var _core_base_alphas: Array[float] = []
var _core_spread_rates: Array[float] = []
var _helix_mesh: MeshInstance3D
var _helix_material: StandardMaterial3D
var _spread_multiplier: float = 1.55
var _beam_lights: Array[OmniLight3D] = []


func configure(
	start: Vector3,
	finish: Vector3,
	beam_texture: Texture2D,
	pixel_size: float,
	tint: Color,
	beam_duration: float = 2.5,
	spread_multiplier: float = 1.55
) -> void:
	duration = maxf(beam_duration, 0.05)
	_spread_multiplier = spread_multiplier
	var direction := finish - start
	var length := direction.length()
	if length <= 0.01:
		queue_free()
		return
	direction /= length
	var reference_up := Vector3.UP
	if absf(direction.dot(reference_up)) > 0.96:
		reference_up = Vector3.RIGHT
	var right := reference_up.cross(direction).normalized()
	var normal := right.cross(direction).normalized()
	global_position = start
	# Local Y follows the shot. This lets the original vertical Railgun strip
	# cover the full discharge while the three outer strands wind around it.
	global_basis = Basis(right, direction, normal).orthonormalized()
	_create_core_plane(beam_texture, pixel_size, tint, length, 0.0, 0.92, 0.42, 1.0)
	_create_core_plane(
		beam_texture,
		pixel_size,
		Color(tint.r, tint.g, tint.b, tint.a * 0.72),
		length,
		PI * 0.5,
		0.74,
		0.38,
		1.0
	)
	# Two faint, only slightly wider copies soften the original strip without
	# turning the shot into a huge flat wall of light.
	for rotation_value in [0.0, PI * 0.5]:
		_create_core_plane(
			beam_texture, pixel_size, tint, length, rotation_value, 0.14, 0.58, 1.10
		)
	_create_three_strand_helix(length, tint, pixel_size)
	_create_dynamic_lights(length, tint)


func _create_core_plane(
	beam_texture: Texture2D,
	pixel_size: float,
	tint: Color,
	length: float,
	rotation_y: float,
	base_alpha: float,
	width_scale: float,
	spread_rate: float
) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = beam_texture
	sprite.pixel_size = pixel_size
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.double_sided = true
	sprite.shaded = false
	sprite.transparent = true
	sprite.modulate = Color(tint.r, tint.g, tint.b, base_alpha)
	sprite.position = Vector3(0.0, length * 0.5, 0.0)
	sprite.rotation.y = rotation_y
	var texture_length := maxf(beam_texture.get_height() * pixel_size, 0.01)
	sprite.scale = Vector3(width_scale, length / texture_length, 1.0)
	add_child(sprite)
	_core_sprites.append(sprite)
	_core_base_scales.append(sprite.scale)
	_core_base_alphas.append(base_alpha)
	_core_spread_rates.append(spread_rate)


func _create_three_strand_helix(
	length: float,
	tint: Color,
	pixel_size: float
) -> void:
	var mesh := ArrayMesh.new()
	var radius := maxf(pixel_size * 2.6, 0.024)
	var width := maxf(pixel_size * 0.78, 0.007)
	for strand in 3:
		var phase := TAU * float(strand) / 3.0
		_add_helix_surface(mesh, length, radius, width, phase, false)
		_add_helix_surface(mesh, length, radius, width, phase, true)

	_helix_material = StandardMaterial3D.new()
	_helix_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_helix_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_helix_material.albedo_color = tint
	_helix_material.emission_enabled = true
	_helix_material.emission = Color(tint.r, tint.g, tint.b)
	_helix_material.emission_energy_multiplier = 0.82

	_helix_mesh = MeshInstance3D.new()
	_helix_mesh.mesh = mesh
	for surface_index in mesh.get_surface_count():
		_helix_mesh.set_surface_override_material(surface_index, _helix_material)
	add_child(_helix_mesh)


func _add_helix_surface(
	mesh: ArrayMesh,
	length: float,
	radius: float,
	width: float,
	phase: float,
	radial_ribbon: bool
) -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var segments := clampi(ceili(length * 0.42), 28, 72)
	for segment in segments + 1:
		var ratio := float(segment) / float(segments)
		var angle := phase + ratio * TAU * 3.35
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var tangent := Vector3(-sin(angle), 0.0, cos(angle))
		var side := (radial if radial_ribbon else tangent) * width * 0.5
		var center := radial * radius + Vector3.UP * length * ratio
		vertices.append(center - side)
		vertices.append(center + side)
		uvs.append(Vector2(0.0, ratio * 8.0))
		uvs.append(Vector2(1.0, ratio * 8.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)


func _create_dynamic_lights(length: float, tint: Color) -> void:
	if has_node("/root/GraphicsSettings") and not get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank"):
		return
	for ratio in [0.04, 0.42, 0.78]:
		var light := OmniLight3D.new()
		light.position = Vector3(0.0, length * ratio, 0.0)
		light.light_color = Color(tint.r, tint.g, tint.b)
		light.light_energy = 0.92 if ratio < 0.1 else 0.28
		light.omni_range = 5.0 if ratio < 0.1 else 3.3
		light.shadow_enabled = false
		add_child(light)
		light.add_to_group(&"dynamic_weapon_lights")
		_beam_lights.append(light)


func _process(delta: float) -> void:
	_elapsed += delta
	var ratio := clampf(_elapsed / duration, 0.0, 1.0)
	# Match the reference: a very thin textured discharge with a bright core and
	# a soft halo that fades continuously along the same line. Width grows only
	# slightly; it never becomes a broad ribbon near the end of the fade.
	var fade := smoothstep(0.08, 1.0, ratio)
	var spread := lerpf(
		1.0,
		_spread_multiplier,
			smoothstep(0.30, 1.0, ratio)
	)
	for index in _core_sprites.size():
		var sprite := _core_sprites[index]
		sprite.modulate.a = _core_base_alphas[index] * (1.0 - fade)
		var base_scale := _core_base_scales[index]
		sprite.scale = Vector3(
			base_scale.x * lerpf(
				1.0,
				_core_spread_rates[index],
				smoothstep(0.38, 1.0, ratio)
			),
			base_scale.y * lerpf(1.0, 1.035, ratio),
			base_scale.z
		)
	if _helix_mesh != null:
		_helix_mesh.scale = Vector3(spread, 1.0, spread)
	if _helix_material != null:
		var color := _helix_material.albedo_color
		color.a = 1.0 - fade
		_helix_material.albedo_color = color
	for light: OmniLight3D in _beam_lights:
		light.light_energy *= maxf(1.0 - delta * 2.2, 0.0)
	if ratio >= 1.0:
		queue_free()
