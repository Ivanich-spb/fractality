class_name DrawScene
extends PanelContainer

## Ничья: лёгкая виньетка поверх поля. Боковые котики-бойцы и рамка с
## моргающим котом остаются видны; в центре — крупная надпись «Ничья!».
## Уют добавляют моргающий кот рамки + milk/purr loop (см. CatEyeBlink, AudioManager).

var _title_label: Label
var _status_label: Label
var _showing: bool = false
var _motion_tweens: Array[Tween] = []


func _ready() -> void:
	_ensure_layout()
	hide_draw()


func show_draw(_left_character = null, _right_character = null) -> void:
	_ensure_layout()
	_showing = true
	visible = true
	_refresh_texts()
	_play_motion()


func hide_draw() -> void:
	_ensure_layout()
	_showing = false
	visible = false
	_kill_motion_tweens()


func is_showing() -> bool:
	return _showing and visible


func get_title_text() -> String:
	_ensure_layout()
	return _title_label.text


func get_status_text() -> String:
	_ensure_layout()
	return _status_label.text


func refresh_texts() -> void:
	_ensure_layout()
	_refresh_texts()


func _ensure_layout() -> void:
	if _title_label != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Выше доски (z=10) и баннера (z=80), но ниже finisher/result — иначе текст
	# уезжает под сетку поля.
	z_index = 90

	# Лёгкая виньетка: рамка с моргающим котом и боковые панели остаются видны.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.025, 0.05, 0.30)
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 6)
	center.add_child(stack)

	_title_label = _make_label(40)
	stack.add_child(_title_label)

	_status_label = _make_label(16)
	_status_label.add_theme_color_override("font_color", Color("#d7c6ff"))
	stack.add_child(_status_label)


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#f7f1de"))
	# Обводка, чтобы текст читался поверх сетки/камня.
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _refresh_texts() -> void:
	_title_label.text = tr("UI_DRAW_SCENE_TITLE")
	_status_label.text = tr("UI_DRAW_SCENE_MILK")


func _play_motion() -> void:
	if not is_inside_tree():
		return
	_kill_motion_tweens()
	_title_label.pivot_offset = _title_label.size * 0.5
	var tween := create_tween()
	tween.tween_property(_title_label, "scale", Vector2(1.12, 1.12), 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_title_label, "scale", Vector2.ONE, 0.2)
	_motion_tweens.append(tween)


func _kill_motion_tweens() -> void:
	for tween: Tween in _motion_tweens:
		if tween != null and is_instance_valid(tween):
			tween.kill()
	_motion_tweens.clear()
