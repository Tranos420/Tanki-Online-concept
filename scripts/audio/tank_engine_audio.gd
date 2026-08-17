class_name TankEngineAudio
extends Node3D


@export var tank_path: NodePath = NodePath("..")
@export_file("*.mp3", "*.wav", "*.ogg") var idle_sound_path: String
@export_file("*.mp3", "*.wav", "*.ogg") var acceleration_sound_path: String
@export_file("*.mp3", "*.wav", "*.ogg") var moving_loop_path: String
@export_range(-40.0, 18.0, 0.1) var idle_volume_db: float = 12.0
@export_range(-40.0, 6.0, 0.1) var moving_volume_db: float = -5.0
@export_range(1.0, 150.0, 1.0) var audible_distance_m: float = 60.0

var _tank: TankController
var _previous_throttle: float = 0.0
var _previous_direction: float = 0.0
var _acceleration_releasing: bool = false

@onready var idle_player: AudioStreamPlayer3D = get_node("Idle") as AudioStreamPlayer3D
@onready var acceleration_player: AudioStreamPlayer3D = (
	get_node("Acceleration") as AudioStreamPlayer3D
)
@onready var moving_player: AudioStreamPlayer3D = get_node("Moving") as AudioStreamPlayer3D


func _ready() -> void:
	_tank = get_node_or_null(tank_path) as TankController
	_setup_player(idle_player, idle_sound_path, true)
	_setup_player(acceleration_player, acceleration_sound_path, false)
	_setup_player(moving_player, moving_loop_path, true)
	if idle_player.stream != null:
		idle_player.play()
	if moving_player.stream != null:
		moving_player.play()


func _physics_process(delta: float) -> void:
	if _tank == null:
		return
	var speed_limit := maxf(
		_tank.handling.maximum_speed if _tank.handling != null else 1.0,
		1.0
	)
	var speed_ratio := clampf(absf(_tank.last_forward_speed) / speed_limit, 0.0, 1.0)
	var throttle := absf(_tank.last_throttle)
	var effort := clampf(maxf(speed_ratio, throttle * 0.78), 0.0, 1.0)

	var direction := signf(_tank.last_throttle) if throttle > 0.15 else 0.0
	var direction_changed := (
		direction != 0.0
		and _previous_direction != 0.0
		and direction != _previous_direction
	)
	if (
		(throttle > 0.15 and _previous_throttle <= 0.15 or direction_changed)
		and acceleration_player.stream != null
	):
		acceleration_player.pitch_scale = lerpf(0.96, 1.08, speed_ratio)
		acceleration_player.volume_db = -6.0
		acceleration_player.play()
		_acceleration_releasing = false
	elif throttle <= 0.15 and _previous_throttle > 0.15:
		_acceleration_releasing = true
	_previous_throttle = throttle
	if direction != 0.0:
		_previous_direction = direction

	var acceleration_blend := 1.0
	if acceleration_player.playing:
		var stream_length := maxf(acceleration_player.stream.get_length(), 0.01)
		var playback_ratio := clampf(
			acceleration_player.get_playback_position() / stream_length,
			0.0,
			1.0
		)
		# The authored acceleration clip owns the first two thirds of the onset.
		# The movement loop enters only near its tail, avoiding the old audible
		# jump from the clip's opening directly into a mismatched loop segment.
		acceleration_blend = smoothstep(0.62, 0.94, playback_ratio)
		var acceleration_target := -60.0 if _acceleration_releasing else -6.0
		acceleration_player.volume_db = move_toward(
			acceleration_player.volume_db,
			acceleration_target,
			delta * (95.0 if _acceleration_releasing else 22.0)
		)
		if _acceleration_releasing and acceleration_player.volume_db <= -58.0:
			acceleration_player.stop()
			_acceleration_releasing = false
			acceleration_blend = 1.0

	# The legacy idle sample is mastered about 16 dB quieter than the movement
	# loop. Keep it audible at rest and let it remain underneath low-speed motion.
	var idle_target := lerpf(idle_volume_db, -15.0, effort)
	var moving_effort := effort * acceleration_blend
	var moving_target := lerpf(-36.0, moving_volume_db, moving_effort)
	idle_player.volume_db = move_toward(idle_player.volume_db, idle_target, delta * 22.0)
	moving_player.volume_db = move_toward(
		moving_player.volume_db,
		moving_target,
		delta * 24.0
	)
	moving_player.pitch_scale = lerpf(0.82, 1.24, speed_ratio)


func _setup_player(
	player: AudioStreamPlayer3D,
	path: String,
	should_loop: bool
) -> void:
	player.max_distance = audible_distance_m
	player.unit_size = 8.0
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var loaded_stream := load(path) as AudioStream
	if loaded_stream == null:
		return
	loaded_stream = loaded_stream.duplicate()
	if loaded_stream is AudioStreamMP3:
		(loaded_stream as AudioStreamMP3).loop = should_loop
	elif loaded_stream is AudioStreamWAV:
		(loaded_stream as AudioStreamWAV).loop_mode = (
			AudioStreamWAV.LOOP_FORWARD if should_loop else AudioStreamWAV.LOOP_DISABLED
		)
	player.stream = loaded_stream
