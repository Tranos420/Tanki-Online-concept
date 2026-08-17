class_name PlasmaProjectile
extends Node3D

var direction: Vector3
var speed: float
var remaining_range: float
var impact_impulse: float
var damage: float
var owner_body: RigidBody3D
var radius: float
var visual_texture: Texture2D
var launch_texture: Texture2D
var visual_frames: int = 1
var visual_fps: float = 30.0
var start_tint: Color = Color.WHITE
var end_tint: Color = Color.WHITE
var color_hold_duration: float = 0.05
var launch_duration: float = 0.0
var impact_texture: Texture2D
var impact_frames: int = 10
var impact_fps: float = 35.0
var impact_pixel_size: float = 0.009
var _age: float = 0.0
var _sprite: Sprite3D
var _transition_sprite: Sprite3D
var _light: OmniLight3D


func configure(
	shot_direction: Vector3,
	shot_speed: float,
	max_range: float,
	impulse: float,
	shot_damage: float,
	body: RigidBody3D,
	projectile_radius: float,
	shot_texture: Texture2D,
	shot_launch_texture: Texture2D,
	shot_frames: int,
	shot_fps: float,
	shot_start_tint: Color,
	shot_end_tint: Color,
	shot_color_hold_duration: float,
	shot_launch_duration: float,
	explosion_texture: Texture2D,
	explosion_frames: int,
	explosion_fps: float,
	explosion_pixel_size: float
) -> void:
	direction = shot_direction.normalized()
	speed = shot_speed
	remaining_range = max_range
	impact_impulse = impulse
	damage = shot_damage
	owner_body = body
	radius = projectile_radius
	visual_texture = shot_texture
	launch_texture = shot_launch_texture
	visual_frames = maxi(shot_frames, 1)
	visual_fps = shot_fps
	start_tint = shot_start_tint
	end_tint = shot_end_tint
	color_hold_duration = maxf(shot_color_hold_duration, 0.0)
	launch_duration = maxf(shot_launch_duration, 0.0)
	impact_texture = explosion_texture
	impact_frames = explosion_frames
	impact_fps = explosion_fps
	impact_pixel_size = explosion_pixel_size
	_sprite = _create_sprite(visual_texture)
	_sprite.modulate = start_tint if launch_texture == null else end_tint
	_sprite.modulate.a = 1.0 if launch_texture == null else 0.0
	if launch_texture != null:
		_transition_sprite = _create_sprite(launch_texture)
		_transition_sprite.modulate = start_tint
		_transition_sprite.modulate.a = 1.0
	# The original Twins charge sprite sheet is the complete projectile. The
	# procedural emissive sphere introduced after M16 washed out its authored
	# plasma detail and made every modification look like a white lamp.
	if not has_node("/root/GraphicsSettings") or get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank"):
		_light = OmniLight3D.new()
		_light.light_color = Color(start_tint.r, start_tint.g, start_tint.b)
		_light.light_energy = 0.060
		_light.omni_range = 1.70
		_light.shadow_enabled = false
		add_child(_light)
		_light.add_to_group(&"dynamic_weapon_lights")


func _physics_process(delta: float) -> void:
	_age += delta
	if _sprite != null:
		var frame_index := floori(_age * visual_fps) % visual_frames
		_sprite.frame = frame_index
		var blend := clampf(
			(_age - color_hold_duration) / maxf(launch_duration, 0.001), 0.0, 1.0
		)
		blend = smoothstep(0.0, 1.0, blend)
		var blended_tint := start_tint.lerp(end_tint, blend)
		if _transition_sprite != null:
			_transition_sprite.frame = frame_index
			# Square-root cross-fade keeps combined coverage above 91% throughout,
			# eliminating the old hard M2 colour cut without making the shot disappear.
			_sprite.modulate = end_tint
			_sprite.modulate.a = sqrt(blend)
			_transition_sprite.modulate = start_tint
			_transition_sprite.modulate.a = sqrt(1.0 - blend)
			if blend >= 1.0:
				_transition_sprite.queue_free()
				_transition_sprite = null
		else:
			_sprite.modulate = blended_tint
			_sprite.modulate.a = 1.0
		if _light != null:
			_light.light_color = Color(blended_tint.r, blended_tint.g, blended_tint.b)
	var travel := minf(speed * delta, remaining_range)
	var from := global_position
	var to := from + direction * travel
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if is_instance_valid(owner_body):
		var exclusions: Array[RID] = [owner_body.get_rid()]
		for node: Node in owner_body.find_children("*", "Area3D", true, false):
			var area := node as Area3D
			if area != null:
				exclusions.append(area.get_rid())
		query.exclude = exclusions
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider := hit["collider"] as CollisionObject3D
		var hit_position: Vector3 = hit["position"]
		var hit_body := _resolve_tank_body(collider)
		if hit_body != null:
			hit_body.apply_weapon_impact(
				direction * impact_impulse,
				hit_position - hit_body.global_position
			)
		elif collider is RigidBody3D:
			(collider as RigidBody3D).apply_impulse(
				direction * impact_impulse,
				hit_position - (collider as RigidBody3D).global_position
			)
		if collider != null and collider.has_method("apply_damage"):
			var attacker := owner_body as TankController if is_instance_valid(owner_body) else null
			collider.call("apply_damage", damage, attacker)
		_spawn_impact(hit_position)
		queue_free()
		return
	global_position = to
	remaining_range -= travel
	if remaining_range <= 0.0:
		queue_free()


func _spawn_impact(position: Vector3) -> void:
	if impact_texture == null:
		return
	var effect := ImpactFlipbook.new()
	effect.configure(
		impact_texture, impact_frames, impact_fps, impact_pixel_size, end_tint
	)
	var parent := get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	parent.add_child(effect)
	effect.global_position = position


func _create_sprite(texture: Texture2D) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.hframes = visual_frames
	sprite.pixel_size = radius * 0.0105
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.double_sided = true
	sprite.shaded = false
	sprite.transparent = true
	add_child(sprite)
	return sprite


func _resolve_tank_body(collider: CollisionObject3D) -> TankController:
	if collider is TankController:
		return collider as TankController
	if collider != null and collider.has_method("get_tank_body"):
		return collider.call("get_tank_body") as TankController
	return null
