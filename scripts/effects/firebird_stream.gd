class_name FirebirdStream
extends Node3D


var emitting: bool = false
var texture: Texture2D
var frame_count: int = 10
var frames_per_second: float = 35.0
var particle_pixel_size: float = 0.022
var particle_speed: float = 20.0
var particle_lifetime: float = 0.55
var particles_per_second: float = 55.0
var spread_degrees: float = 30.0

var _spawn_budget: float = 0.0
var _particles: Array[Dictionary] = []
var _flame_light: OmniLight3D
var _pool_prepared: bool = false


func _ready() -> void:
	_flame_light = OmniLight3D.new()
	_flame_light.name = "FireStreamLight"
	_flame_light.position = Vector3(0.0, 0.0, -2.3)
	_flame_light.light_color = Color(1.0, 0.29, 0.055)
	_flame_light.light_energy = 0.0
	_flame_light.omni_range = 6.8
	_flame_light.shadow_enabled = false
	add_child(_flame_light)
	_flame_light.add_to_group(&"dynamic_weapon_lights")


func _process(delta: float) -> void:
	_update_flame_light(delta)
	if emitting and texture != null:
		_spawn_budget += delta * particles_per_second
		while _spawn_budget >= 1.0:
			_spawn_particle()
			_spawn_budget -= 1.0
	else:
		_spawn_budget = 0.0
	_update_particles(delta)


func prepare_pool() -> void:
	var required := clampi(ceili(particles_per_second * particle_lifetime) + 8, 28, 56)
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	while _particles.size() < required:
		var sprite := Sprite3D.new()
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.double_sided = true
		sprite.shaded = false
		sprite.transparent = true
		sprite.visible = false
		parent.add_child(sprite)
		_particles.append({
			"node": sprite,
			"active": false,
			"velocity": Vector3.ZERO,
			"age": 0.0,
			"lifetime": 1.0,
			"start_scale": 0.2,
			"end_scale": 1.0,
			"tint": Color.WHITE,
		})
	for particle: Dictionary in _particles:
		var pooled_sprite := particle["node"] as Sprite3D
		if not is_instance_valid(pooled_sprite):
			continue
		pooled_sprite.texture = texture
		pooled_sprite.hframes = frame_count
	_pool_prepared = true


func _spawn_particle() -> void:
	if not _pool_prepared:
		prepare_pool()
	var particle: Dictionary = {}
	for candidate: Dictionary in _particles:
		if not bool(candidate["active"]):
			particle = candidate
			break
	if particle.is_empty():
		return
	var sprite := particle["node"] as Sprite3D
	if not is_instance_valid(sprite):
		return
	sprite.texture = texture
	sprite.hframes = frame_count
	sprite.frame = randi_range(0, maxi(frame_count - 1, 0))
	sprite.pixel_size = particle_pixel_size * randf_range(0.9, 1.18)
	sprite.visible = true
	var half_angle := deg_to_rad(spread_degrees * 0.5)
	var local_direction := Vector3(
		tan(randf_range(-half_angle, half_angle)),
		tan(randf_range(-half_angle, half_angle)),
		-1.0
	).normalized()
	var world_direction := (global_basis * local_direction).normalized()
	# Preserve the original texture colour on most flamelets. A small minority
	# receives a warm variation so the stream feels alive without turning every
	# frame into the same artificial orange card.
	var particle_tint := Color.WHITE
	if randf() >= 0.80:
		particle_tint = [
			Color(1.10, 0.84, 0.58),
			Color(1.12, 0.60, 0.38),
			Color(1.08, 0.97, 0.78),
		].pick_random()
	# Begin just beyond the real muzzle marker, small enough to look as if the
	# flame is born inside the nozzle before it rapidly expands.
	sprite.global_position = global_position + world_direction * 0.10
	particle["active"] = true
	particle["velocity"] = world_direction * particle_speed * randf_range(0.82, 1.12)
	particle["age"] = 0.0
	particle["lifetime"] = particle_lifetime * randf_range(0.82, 1.18)
	particle["start_scale"] = randf_range(0.16, 0.24)
	particle["end_scale"] = randf_range(0.86, 1.06)
	particle["tint"] = particle_tint


func _update_particles(delta: float) -> void:
	for particle: Dictionary in _particles:
		if not bool(particle["active"]):
			continue
		var sprite := particle["node"] as Sprite3D
		if not is_instance_valid(sprite):
			particle["active"] = false
			continue
		particle["age"] = float(particle["age"]) + delta
		var ratio: float = float(particle["age"]) / float(particle["lifetime"])
		if ratio >= 1.0:
			sprite.visible = false
			particle["active"] = false
			continue
		sprite.global_position += (particle["velocity"] as Vector3) * delta
		sprite.frame = mini(floori(ratio * frame_count), frame_count - 1)
		var alpha := 1.0 - smoothstep(0.52, 1.0, ratio)
		var tint: Color = particle["tint"]
		sprite.modulate = Color(tint.r, tint.g, tint.b, alpha * 0.92)
		var growth := smoothstep(0.0, 0.48, ratio)
		var size := lerpf(
			float(particle["start_scale"]), float(particle["end_scale"]), growth
		)
		sprite.scale = Vector3.ONE * size


func _update_flame_light(delta: float) -> void:
	if _flame_light == null:
		return
	var setting_enabled := true
	if has_node("/root/GraphicsSettings"):
		setting_enabled = get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank")
	var target_energy := 0.86 if emitting and setting_enabled else 0.0
	_flame_light.light_energy = move_toward(
		_flame_light.light_energy, target_energy, delta * 8.0
	)


func _exit_tree() -> void:
	for particle: Dictionary in _particles:
		var sprite := particle["node"] as Sprite3D
		if is_instance_valid(sprite):
			sprite.queue_free()
	_particles.clear()
	_pool_prepared = false
