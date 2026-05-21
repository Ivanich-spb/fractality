class_name CatEyeBlink
extends Control

## «Моргающие глаза» кота, встроенного в рамку поля (meta_board_frame_v5b).
## Накрывает светящиеся глаза «веками» цвета камня с разными паттернами морганий.
## Координаты — в пространстве field_frame (466x466), вычислены по ассету.

const LID_COLOR := Color("#2c303a")
const LEFT_EYE := Rect2(182, 53, 30, 22)
const RIGHT_EYE := Rect2(241, 53, 30, 22)

var _left: ColorRect
var _right: ColorRect
var _active: bool = false
var _run_id: int = 0
var _tween: Tween


func _ready() -> void:
	_ensure_layout()


func _ensure_layout() -> void:
	if _left != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	_left = _make_lid(LEFT_EYE)
	_right = _make_lid(RIGHT_EYE)
	add_child(_left)
	add_child(_right)


func _make_lid(r: Rect2) -> ColorRect:
	var lid := ColorRect.new()
	lid.position = r.position
	lid.size = r.size
	lid.color = Color(LID_COLOR.r, LID_COLOR.g, LID_COLOR.b, 0.0)
	lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lid


func start_blinking() -> void:
	_ensure_layout()
	if _active:
		return
	_active = true
	_run_id += 1
	_loop(_run_id)


func stop_blinking() -> void:
	_ensure_layout()
	_active = false
	_run_id += 1
	_kill_tween()
	_left.color.a = 0.0
	_right.color.a = 0.0


func is_blinking_for_test() -> bool:
	return _active


func _loop(run_id: int) -> void:
	while _active and run_id == _run_id and is_inside_tree():
		await get_tree().create_timer(randf_range(0.7, 2.3)).timeout
		if not _active or run_id != _run_id or not is_inside_tree():
			return
		await _play_pattern()


## Разные паттерны: оба моргают, двойное моргание, подмигивание левым/правым.
func _play_pattern() -> void:
	match randi() % 4:
		0:
			await _blink([_left, _right])
		1:
			await _blink([_left, _right])
			if _active:
				await _blink([_left, _right])
		2:
			await _blink([_left])
		_:
			await _blink([_right])


func _blink(lids: Array) -> void:
	if not is_inside_tree():
		return
	_kill_tween()
	_tween = create_tween()
	for lid: ColorRect in lids:
		_tween.parallel().tween_property(lid, "color:a", 1.0, 0.06)
	_tween.tween_interval(0.05)
	for lid: ColorRect in lids:
		_tween.parallel().tween_property(lid, "color:a", 0.0, 0.10)
	await _tween.finished


func _kill_tween() -> void:
	if _tween != null and is_instance_valid(_tween):
		_tween.kill()
	_tween = null
