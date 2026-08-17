class_name RuntimeAssetLoader
extends RefCounted


static var _texture_cache: Dictionary = {}
static var _audio_cache: Dictionary = {}


static func load_texture(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var imported := load(path) as Texture2D
		if imported != null:
			_texture_cache[path] = imported
			return imported
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	var image := Image.new()
	var extension := path.get_extension().to_lower()
	var error := ERR_FILE_UNRECOGNIZED
	match extension:
		"png":
			error = image.load_png_from_buffer(bytes)
		"jpg", "jpeg":
			error = image.load_jpg_from_buffer(bytes)
		"webp":
			error = image.load_webp_from_buffer(bytes)
	if error != OK:
		push_warning("Could not decode original texture: %s" % path)
		return null
	if maxi(image.get_width(), image.get_height()) >= 512 and not image.has_mipmaps():
		image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_texture_cache[path] = texture
	return texture


static func load_mp3(path: String) -> AudioStreamMP3:
	if _audio_cache.has(path):
		return (_audio_cache[path] as AudioStreamMP3).duplicate() as AudioStreamMP3
	var stream: AudioStreamMP3
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStreamMP3
	elif FileAccess.file_exists(path):
		stream = AudioStreamMP3.new()
		stream.data = FileAccess.get_file_as_bytes(path)
	if stream == null:
		push_warning("Could not decode original MP3: %s" % path)
		return null
	_audio_cache[path] = stream
	return stream.duplicate() as AudioStreamMP3
