class_name TurretController
extends Node3D


@export var player_control: bool = true
@export_range(1.0, 360.0, 1.0) var rotation_speed_degrees: float = 52.0
@export_range(1.0, 720.0, 1.0) var centering_speed_degrees: float = 78.0
@export_file("*.mp3", "*.wav", "*.ogg") var rotation_sound_path: String = (
	"res://assets/local_generated/audio/turrets/rotation.mp3"
)
@export_range(-40.0, 6.0, 0.1) var rotation_volume_db: float = -7.0
@export_range(0.01, 1.0, 0.01) var audio_fade_in_seconds: float = 0.10
@export_range(0.01, 1.0, 0.01) var audio_fade_out_seconds: float = 0.07

var last_input: float = 0.0
var _rotation_audio: AudioStreamPlayer3D
var ai_target: Node3D
var ai_target_point: Vector3 = Vector3.ZERO
var ai_has_target: bool = false


func _ready() -> void:
	_rotation_audio = AudioStreamPlayer3D.new()
	_rotation_audio.name = "TurretRotationAudio"
	_rotation_audio.volume_db = -60.0
	_rotation_audio.bus = &"SFX"
	_rotation_audio.max_distance = 55.0
	add_child(_rotation_audio)
	if ResourceLoader.exists(rotation_sound_path):
		var stream := (load(rotation_sound_path) as AudioStream).duplicate()
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		elif stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_rotation_audio.stream = stream


func _physics_process(delta: float) -> void:
	var owner_tank := get_parent().get_parent() as TankController
	if owner_tank != null and not owner_tank.is_alive:
		last_input = 0.0
		ai_has_target = false
		_update_rotation_audio(delta, false)
		return
	if not player_control:
		last_input = 0.0
		if ai_has_target:
			_aim_at_world_point(ai_target_point, delta)
		_update_rotation_audio(delta, ai_has_target)
		return

	last_input = Input.get_axis(&"turret_left", &"turret_right")
	if Input.is_action_pressed(&"center_turret"):
		rotation.y = _move_toward_angle(
			rotation.y,
			0.0,
			deg_to_rad(centering_speed_degrees) * delta
		)
	elif not is_zero_approx(last_input):
		rotation.y -= last_input * deg_to_rad(rotation_speed_degrees) * delta
		rotation.y = wrapf(rotation.y, -PI, PI)

	rotation.x = 0.0
	rotation.z = 0.0
	var centering_motion := (
		Input.is_action_pressed(&"center_turret") and absf(rotation.y) > 0.001
	)
	_update_rotation_audio(delta, not is_zero_approx(last_input) or centering_motion)


func _update_rotation_audio(delta: float, rotating: bool) -> void:
	if _rotation_audio == null or _rotation_audio.stream == null:
		return
	if rotating and not _rotation_audio.playing:
		_rotation_audio.play()
	var target_volume := rotation_volume_db if rotating else -60.0
	var fade_seconds := audio_fade_in_seconds if rotating else audio_fade_out_seconds
	_rotation_audio.volume_db = move_toward(
		_rotation_audio.volume_db,
		target_volume,
		delta * 60.0 / maxf(fade_seconds, 0.01)
	)
	if not rotating and _rotation_audio.volume_db <= -59.0:
		_rotation_audio.stop()


func get_relative_angle_degrees() -> float:
	return rad_to_deg(rotation.y)


func set_ai_aim(point: Vector3, active: bool = true) -> void:
	ai_target_point = point
	ai_has_target = active


func _aim_at_world_point(point: Vector3, delta: float) -> void:
	var parent_3d := get_parent_node_3d()
	if parent_3d == null:
		return
	var local_direction := parent_3d.global_basis.inverse() * (point - global_position)
	if local_direction.length_squared() < 0.001:
		return
	var desired_yaw := atan2(-local_direction.x, -local_direction.z)
	rotation.y = _move_toward_angle(
		rotation.y,
		desired_yaw,
		deg_to_rad(rotation_speed_degrees) * delta
	)
	rotation.x = 0.0
	rotation.z = 0.0


func _move_toward_angle(from: float, to: float, maximum_delta: float) -> float:
	var difference := wrapf(to - from, -PI, PI)
	return from + clampf(difference, -maximum_delta, maximum_delta)
