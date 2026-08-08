class_name ArenaAmbientAudio
extends AudioStreamPlayer


@export_file("*.mp3", "*.wav", "*.ogg") var ambient_sound_path: String


func _ready() -> void:
	if ambient_sound_path.is_empty() or not ResourceLoader.exists(ambient_sound_path):
		return
	var loaded_stream := load(ambient_sound_path) as AudioStream
	if loaded_stream == null:
		return
	loaded_stream = loaded_stream.duplicate()
	if loaded_stream is AudioStreamMP3:
		(loaded_stream as AudioStreamMP3).loop = true
	elif loaded_stream is AudioStreamWAV:
		(loaded_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream = loaded_stream
	play()
