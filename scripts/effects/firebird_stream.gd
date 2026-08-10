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


func _spawn_particle() -> void:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.hframes = frame_count
	sprite.frame = randi_range(0, maxi(frame_count - 1, 0))
	sprite.pixel_size = particle_pixel_size * randf_range(0.9, 1.18)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.double_sided = true
	sprite.shaded = false
	sprite.transparent = true
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	parent.add_child(sprite)
	var half_angle := deg_to_rad(spread_degrees * 0.5)
	var local_direction := Vector3(
		tan(randf_range(-half_angle, half_angle)),
		tan(randf_range(-half_angle, half_angle)),
		-1.0
	).normalized()
	var world_direction := (global_basis * local_direction).normalized()
	# Begin just beyond the real muzzle marker, small enough to look as if the
	# flame is born inside the nozzle before it rapidly expands.
	sprite.global_position = global_position + world_direction * 0.10
	_particles.append({
		"node": sprite,
		"velocity": world_direction * particle_speed * randf_range(0.82, 1.12),
		"age": 0.0,
		"lifetime": particle_lifetime * randf_range(0.82, 1.18),
		"start_scale": randf_range(0.18, 0.28),
		"end_scale": randf_range(0.86, 1.06),
	})


func _update_particles(delta: float) -> void:
	for index in range(_particles.size() - 1, -1, -1):
		var particle: Dictionary = _particles[index]
		var sprite := particle["node"] as Sprite3D
		if not is_instance_valid(sprite):
			_particles.remove_at(index)
			continue
		particle["age"] = float(particle["age"]) + delta
		var ratio: float = float(particle["age"]) / float(particle["lifetime"])
		if ratio >= 1.0:
			sprite.queue_free()
			_particles.remove_at(index)
			continue
		sprite.global_position += (particle["velocity"] as Vector3) * delta
		sprite.frame = mini(floori(ratio * frame_count), frame_count - 1)
		var alpha := 1.0 - smoothstep(0.52, 1.0, ratio)
		sprite.modulate = Color(1.0, 0.68, 0.32, alpha * 0.88)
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
	var target_energy := 1.10 if emitting and setting_enabled else 0.0
	_flame_light.light_energy = move_toward(
		_flame_light.light_energy, target_energy, delta * 8.0
	)


func _exit_tree() -> void:
	for particle: Dictionary in _particles:
		var sprite := particle["node"] as Sprite3D
		if is_instance_valid(sprite):
			sprite.queue_free()
	_particles.clear()
