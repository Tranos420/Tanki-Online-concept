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
var visual_frames: int = 1
var visual_fps: float = 30.0
var start_tint: Color = Color.WHITE
var end_tint: Color = Color.WHITE
var impact_texture: Texture2D
var impact_frames: int = 10
var impact_fps: float = 35.0
var impact_pixel_size: float = 0.009
var _age: float = 0.0
var _sprite: Sprite3D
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
	shot_frames: int,
	shot_fps: float,
	shot_start_tint: Color,
	shot_end_tint: Color,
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
	visual_frames = maxi(shot_frames, 1)
	visual_fps = shot_fps
	start_tint = shot_start_tint
	end_tint = shot_end_tint
	impact_texture = explosion_texture
	impact_frames = explosion_frames
	impact_fps = explosion_fps
	impact_pixel_size = explosion_pixel_size
	_sprite = Sprite3D.new()
	_sprite.texture = visual_texture
	_sprite.hframes = visual_frames
	_sprite.pixel_size = radius * 0.0105
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.double_sided = true
	_sprite.shaded = false
	_sprite.transparent = true
	add_child(_sprite)
	if not has_node("/root/GraphicsSettings") or get_node("/root/GraphicsSettings").is_enabled(&"light_from_tank"):
		_light = OmniLight3D.new()
		_light.light_color = Color(start_tint.r, start_tint.g, start_tint.b)
		_light.light_energy = 0.68
		_light.omni_range = 3.6
		_light.shadow_enabled = false
		add_child(_light)
		_light.add_to_group(&"dynamic_weapon_lights")


func _physics_process(delta: float) -> void:
	_age += delta
	if _sprite != null:
		_sprite.frame = floori(_age * visual_fps) % visual_frames
		var color_ratio := clampf(_age / 0.16, 0.0, 1.0)
		_sprite.modulate = start_tint.lerp(end_tint, color_ratio)
		_sprite.modulate.a *= 0.78
		if _light != null:
			_light.light_color = Color(_sprite.modulate.r, _sprite.modulate.g, _sprite.modulate.b)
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


func _resolve_tank_body(collider: CollisionObject3D) -> TankController:
	if collider is TankController:
		return collider as TankController
	if collider != null and collider.has_method("get_tank_body"):
		return collider.call("get_tank_body") as TankController
	return null
