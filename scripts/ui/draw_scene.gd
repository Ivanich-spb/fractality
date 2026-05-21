class_name DrawScene
extends PanelContainer

## Comic relief payoff при ничьей: дискошар, молочко и fallback под будущие ассеты.

var _title_label: Label
var _status_label: Label
var _disco_texture: TextureRect
var _disco_fallback: Label
var _cats_texture: TextureRect
var _left_label: Label
var _right_label: Label
var _left_character = null
var _right_character = null
var _showing: bool = false
var _motion_tweens: Array[Tween] = []

const DISCO_PATH := "res://assets/sprites/draw_scene/disco_ball.png"
const CATS_DRINKING_PATH := "res://assets/sprites/draw_scene/cats_drinking_loop.png"


func _ready() -> void:
	_ensure_layout()
	hide_draw()


func show_draw(left_character, right_character) -> void:
	_ensure_layout()
	_left_character = left_character
	_right_character = right_character
	_showing = true
	visible = true
	_refresh_texts()
	_play_placeholder_motion()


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


func has_draw_assets() -> bool:
	_ensure_layout()
	return _disco_texture.texture != null and _cats_texture.texture != null


func refresh_texts() -> void:
	_ensure_layout()
	_refresh_texts()
	_refresh_sprites()


func _ensure_layout() -> void:
	if _title_label != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.025, 0.05, 0.70)
	style.border_color = Color("#d7c6ff")
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 104)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 104)
	margin.add_theme_constant_override("margin_bottom", 78)
	add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 5)
	margin.add_child(stack)

	_disco_texture = TextureRect.new()
	_disco_texture.custom_minimum_size = Vector2(34, 34)
	_disco_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_disco_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_disco_texture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_disco_texture)

	_disco_fallback = _make_label("*", 24)
	_disco_fallback.name = "DiscoFallback"
	_disco_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_disco_fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disco_fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_disco_fallback.add_theme_color_override("font_color", Color("#d7c6ff"))
	_disco_texture.add_child(_disco_fallback)

	_title_label = _make_label("", 18)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_title_label)

	var milk_row := HBoxContainer.new()
	milk_row.alignment = BoxContainer.ALIGNMENT_CENTER
	milk_row.add_theme_constant_override("separation", 20)
	stack.add_child(milk_row)

	_left_label = _make_label("", 13)
	_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	milk_row.add_child(_left_label)

	_right_label = _make_label("", 13)
	_right_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	milk_row.add_child(_right_label)

	_cats_texture = TextureRect.new()
	_cats_texture.custom_minimum_size = Vector2(134, 38)
	_cats_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cats_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cats_texture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_cats_texture)

	_status_label = _make_label("", 12)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_status_label)


func _make_label(label_text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#f7f1de"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _refresh_texts() -> void:
	_title_label.text = tr("UI_DRAW_SCENE_TITLE")
	_status_label.text = tr("UI_DRAW_SCENE_MILK")
	_left_label.text = _character_name(_left_character) + "\n[ milk ]"
	_right_label.text = _character_name(_right_character) + "\n[ milk ]"
	_refresh_sprites()


func _play_placeholder_motion() -> void:
	if not is_inside_tree():
		return
	_kill_motion_tweens()

	# Заголовок: pop + лёгкое покачивание.
	_title_label.pivot_offset = _title_label.size * 0.5
	var title_tween := create_tween()
	title_tween.tween_property(_title_label, "scale", Vector2(1.12, 1.12), 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	title_tween.tween_property(_title_label, "scale", Vector2.ONE, 0.2)
	_motion_tweens.append(title_tween)

	# Дискошар: непрерывное вращение.
	if _disco_texture != null:
		_disco_texture.pivot_offset = _disco_texture.size * 0.5
		var disco_tween := create_tween().set_loops()
		disco_tween.tween_property(_disco_texture, "rotation", TAU, 2.4) \
			.from(0.0).set_trans(Tween.TRANS_LINEAR)
		_motion_tweens.append(disco_tween)

	# Котики пьют молочко: мягкое покачивание.
	if _cats_texture != null:
		_cats_texture.pivot_offset = _cats_texture.size * 0.5
		var sway := create_tween().set_loops()
		sway.tween_property(_cats_texture, "rotation", deg_to_rad(2.5), 0.9) \
			.set_trans(Tween.TRANS_SINE)
		sway.tween_property(_cats_texture, "rotation", deg_to_rad(-2.5), 0.9) \
			.set_trans(Tween.TRANS_SINE)
		_motion_tweens.append(sway)


func _kill_motion_tweens() -> void:
	for tween: Tween in _motion_tweens:
		if tween != null and is_instance_valid(tween):
			tween.kill()
	_motion_tweens.clear()


func _character_name(character) -> String:
	return "?" if character == null else character.display_name


func _refresh_sprites() -> void:
	_set_texture(_disco_texture, DISCO_PATH)
	_set_texture(_cats_texture, CATS_DRINKING_PATH)


func _set_texture(target: TextureRect, path: String) -> void:
	if target == null:
		return
	if path.is_empty() or (not ResourceLoader.exists(path) and not FileAccess.file_exists(path)):
		target.texture = null
		target.visible = true
		if target == _disco_texture and _disco_fallback != null:
			_disco_fallback.visible = true
		return
	var texture := _load_texture(path)
	target.texture = texture
	target.visible = texture != null
	if target == _disco_texture and _disco_fallback != null:
		_disco_fallback.visible = texture == null


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load(path) != OK:
		return null
	return ImageTexture.create_from_image(image)
