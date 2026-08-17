class_name RailgunChargeEffect
extends Node3D


var _sprites: Array[Sprite3D] = []
var _rings: Array[MeshInstance3D] = []
var _ring_materials: Array[StandardMaterial3D] = []
var _charge_duration: float = 1.0
var _elapsed: float = 0.0
var _tint: Color = Color.WHITE
var _charge_light: OmniLight3D
var _maximum_light_energy: float = 2.4
var _light_range: float = 7.2


func configure(
	textures: Array[Texture2D],
	charge_duration: float,
	tint: Color,
	maximum_light_energy: float = 2.4,
	light_range: float = 7.2
) -> void:
	_charge_duration = maxf(charge_duration, 0.05)
	_tint = tint
	_maximum_light_energy = maximum_light_energy
	_light_range = light_range
	# Every charge frame is anchored to the MuzzlePoint. Nothing extends back
	# through the turret body: the source textures, rings and light all live at
	# the physical tip, exactly where the Railgun discharges.
	for index in textures.size():
		var sprite := Sprite3D.new()
		sprite.texture = textures[index]
		sprite.pixel_size = 0.0054 + index * 0.00032
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.double_sided = true
		sprite.shaded = false
		sprite.transparent = true
		sprite.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		sprite.position = Vector3(0.0, 0.0, -0.035 - index * 0.006)
		sprite.scale = Vector3.ONE * 0.20
		add_child(sprite)
		_sprites.append(sprite)
	_create_tip_rings()
	if not has_node("/root/GraphicsSettings") or get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank"):
		_charge_light = OmniLight3D.new()
		_charge_light.position = Vector3(0.0, 0.0, -0.04)
		_charge_light.light_color = Color(tint.r, tint.g, tint.b)
		_charge_light.light_energy = 0.0
		_charge_light.omni_range = _light_range
		_charge_light.shadow_enabled = false
		add_child(_charge_light)
		_charge_light.add_to_group(&"dynamic_weapon_lights")


func _create_tip_rings() -> void:
	for ring_index in 2:
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.31 + ring_index * 0.09
		ring_mesh.outer_radius = 0.36 + ring_index * 0.09
		ring_mesh.rings = 28
		ring_mesh.ring_segments = 10
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(_tint.r, _tint.g, _tint.b, 0.0)
		material.emission_enabled = true
		material.emission = Color(_tint.r, _tint.g, _tint.b)
		material.emission_energy_multiplier = 0.0
		ring_mesh.material = material
		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.rotation.x = PI * 0.5
		ring.position.z = -0.025 - ring_index * 0.018
		add_child(ring)
		_rings.append(ring)
		_ring_materials.append(material)


func _process(delta: float) -> void:
	_elapsed += delta
	var charge_ratio := clampf(_elapsed / _charge_duration, 0.0, 1.0)
	var charge_curve := smoothstep(0.0, 1.0, charge_ratio)
	var pulse := 1.0 + sin(_elapsed * 17.0) * 0.045 * charge_curve
	if _charge_light != null:
		_charge_light.light_energy = _maximum_light_energy * charge_curve * pulse
	# Three authored images cross-fade at the tip. The first appears immediately,
	# the second condenses, and the third becomes the final discharge bloom.
	var frame_progress := charge_ratio * 3.0
	for index in _sprites.size():
		var sprite := _sprites[index]
		var local_frame := clampf(frame_progress - float(index), 0.0, 1.0)
		var fade_in := smoothstep(0.0, 0.25, local_frame)
		var fade_out := (
			1.0
			if index == _sprites.size() - 1
			else 1.0 - smoothstep(0.62, 1.0, local_frame)
		)
		var growth := lerpf(0.22, 0.82 + index * 0.06, charge_curve)
		sprite.scale = Vector3.ONE * growth * (1.0 + sin(_elapsed * 10.0) * 0.025)
		sprite.modulate = Color(_tint.r, _tint.g, _tint.b, fade_in * fade_out)
	for ring_index in _rings.size():
		var ring := _rings[ring_index]
		var ring_phase := fposmod(charge_ratio + ring_index * 0.32, 1.0)
		ring.scale = Vector3.ONE * lerpf(1.95, 0.42, ring_phase)
		ring.rotation.z += delta * (2.4 if ring_index == 0 else -1.8)
		var alpha := sin(ring_phase * PI) * 0.72 * charge_curve
		_ring_materials[ring_index].albedo_color = Color(
			_tint.r, _tint.g, _tint.b, alpha
		)
		_ring_materials[ring_index].emission_energy_multiplier = 2.6 * alpha

	if _elapsed <= _charge_duration:
		return
	var release_ratio := clampf((_elapsed - _charge_duration) / 0.34, 0.0, 1.0)
	for index in _sprites.size():
		var sprite := _sprites[index]
		sprite.scale = Vector3.ONE * lerpf(0.82 + index * 0.05, 1.72, release_ratio)
		sprite.modulate.a = 1.0 - release_ratio
	for ring_index in _rings.size():
		_rings[ring_index].scale = Vector3.ONE * lerpf(0.46, 2.8, release_ratio)
		_ring_materials[ring_index].albedo_color.a = 1.0 - release_ratio
	if _charge_light != null:
		_charge_light.light_energy *= 1.0 - release_ratio
	if release_ratio >= 1.0:
		queue_free()
