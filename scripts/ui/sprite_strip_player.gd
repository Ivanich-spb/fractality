class_name SpriteStripPlayer
extends TextureRect

## Проигрыватель горизонтального PNG strip: одинаковые кадры слева направо.

var strip_path: String = ""
var frame_size: Vector2i = Vector2i.ZERO
var frame_count: int = 0
var frames_per_second: float = 8.0
var loops: bool = true

var _atlas_texture: AtlasTexture = null
var _current_frame: int = 0
var _elapsed: float = 0.0
var _playing: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)


func load_strip(path: String, requested_frame_size: Vector2i,
		requested_frame_count: int = 0, fps: float = 8.0,
		should_loop: bool = true) -> bool:
	clear_strip()
	if path.is_empty() or requested_frame_size.x <= 0 or requested_frame_size.y <= 0:
		return false

	var source := _load_texture(path)
	if source == null:
		return false

	var available_frames: int = int(source.get_width() / requested_frame_size.x)
	if available_frames <= 0 or source.get_height() < requested_frame_size.y:
		return false

	strip_path = path
	frame_size = requested_frame_size
	frame_count = min(requested_frame_count, available_frames) if requested_frame_count > 0 else available_frames
	frames_per_second = max(0.1, fps)
	loops = should_loop
	_current_frame = 0
	_elapsed = 0.0
	_atlas_texture = AtlasTexture.new()
	_atlas_texture.atlas = source
	texture = _atlas_texture
	visible = true
	_apply_frame()
	_playing = frame_count > 1
	set_process(_playing)
	return true


func clear_strip() -> void:
	strip_path = ""
	frame_size = Vector2i.ZERO
	frame_count = 0
	_current_frame = 0
	_elapsed = 0.0
	_playing = false
	set_process(false)
	texture = null
	_atlas_texture = null
	visible = false


func play_from_start() -> void:
	if frame_count <= 0:
		return
	_current_frame = 0
	_elapsed = 0.0
	_apply_frame()
	_playing = frame_count > 1
	set_process(_playing)


func is_using_strip() -> bool:
	return texture != null and frame_count > 0 and visible


## Bbox непрозрачного контента первого кадра (в координатах кадра).
## Нужен панели, чтобы нормализовать видимый масштаб персонажа независимо
## от того, насколько крупно он нарисован внутри кадра конкретного ассета.
func get_first_frame_content_rect() -> Rect2i:
	if _atlas_texture == null or _atlas_texture.atlas == null:
		return Rect2i()
	if frame_size.x <= 0 or frame_size.y <= 0:
		return Rect2i()
	var img: Image = _atlas_texture.atlas.get_image()
	if img == null:
		return Rect2i()
	var fw: int = min(frame_size.x, img.get_width())
	var fh: int = min(frame_size.y, img.get_height())
	var min_x := fw
	var min_y := fh
	var max_x := -1
	var max_y := -1
	for y: int in fh:
		for x: int in fw:
			if img.get_pixel(x, y).a > 0.3:
				min_x = min(min_x, x)
				max_x = max(max_x, x)
				min_y = min(min_y, y)
				max_y = max(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func get_frame_count_for_test() -> int:
	return frame_count


func get_fps_for_test() -> float:
	return frames_per_second


func _process(delta: float) -> void:
	if not _playing or frame_count <= 1:
		return
	_elapsed += delta
	var frame_duration := 1.0 / frames_per_second
	while _elapsed >= frame_duration:
		_elapsed -= frame_duration
		_current_frame += 1
		if _current_frame >= frame_count:
			if loops:
				_current_frame = 0
			else:
				_current_frame = frame_count - 1
				_playing = false
				set_process(false)
		_apply_frame()


func _apply_frame() -> void:
	if _atlas_texture == null:
		return
	_atlas_texture.region = Rect2(
		Vector2(frame_size.x * _current_frame, 0),
		Vector2(frame_size.x, frame_size.y)
	)


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load(path) != OK:
		return null
	return ImageTexture.create_from_image(image)
