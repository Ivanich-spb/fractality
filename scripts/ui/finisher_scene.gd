class_name FinisherScene
extends PanelContainer

## Post-match payoff-слой для успешного Fractality.
## Пока рисует code-driven placeholder, который позже заменится sprite/audio ассетами.

signal finished()

const PAYOFF_FREEZE := "freeze"
const PAYOFF_SPEAR := "spear"
const DEFAULT_DURATION := 0.9

var _title_label: Label
var _status_label: Label
var _stage_panel: PanelContainer
var _effect_label: Label
var _effect_texture: TextureRect
var _winner_character = null
var _loser_character = null
var _loser_side: String = ""
var _payoff_kind: String = PAYOFF_SPEAR
var _playing: bool = false
var _sprite_path: String = ""


func _ready() -> void:
	_ensure_layout()
	hide_finisher()


func play_finisher(winner_character, loser_character, loser_side: String) -> void:
	_ensure_layout()
	_winner_character = winner_character
	_loser_character = loser_character
	_loser_side = loser_side
	_payoff_kind = _payoff_kind_for(winner_character)
	_playing = true
	visible = true
	_refresh_texts()
	_refresh_style()
	_play_placeholder_motion()

	if is_inside_tree():
		var timer := get_tree().create_timer(DEFAULT_DURATION)
		timer.timeout.connect(_on_timer_timeout)


func hide_finisher() -> void:
	_ensure_layout()
	_playing = false
	visible = false


func finish_now_for_test() -> void:
	_on_timer_timeout()


func is_playing() -> bool:
	return _playing and visible


func get_payoff_kind() -> String:
	return _payoff_kind


func get_loser_side() -> String:
	return _loser_side


func get_status_text() -> String:
	_ensure_layout()
	return _status_label.text


func has_sprite_asset() -> bool:
	_ensure_layout()
	return _effect_texture.texture != null and _effect_texture.visible


func get_sprite_path_for_test() -> String:
	return _sprite_path


func refresh_texts() -> void:
	_ensure_layout()
	_refresh_texts()


func _ensure_layout() -> void:
	if _title_label != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.025, 0.035, 0.68)
	style.border_color = Color("#f7f1de")
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 104)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 104)
	margin.add_theme_constant_override("margin_bottom", 78)
	add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 5)
	margin.add_child(stack)

	_title_label = _make_label("", 14)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_title_label)

	_stage_panel = PanelContainer.new()
	_stage_panel.custom_minimum_size = Vector2(180, 82)
	_stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(_stage_panel)

	var stage_margin := MarginContainer.new()
	stage_margin.add_theme_constant_override("margin_left", 8)
	stage_margin.add_theme_constant_override("margin_top", 8)
	stage_margin.add_theme_constant_override("margin_right", 8)
	stage_margin.add_theme_constant_override("margin_bottom", 8)
	_stage_panel.add_child(stage_margin)

	var effect_stack := Control.new()
	effect_stack.custom_minimum_size = Vector2(164, 66)
	stage_margin.add_child(effect_stack)

	_effect_texture = TextureRect.new()
	_effect_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_effect_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_effect_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_effect_texture.visible = false
	effect_stack.add_child(_effect_texture)

	_effect_label = _make_label("", 18)
	_effect_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_effect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_effect_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	effect_stack.add_child(_effect_label)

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
	var winner_name: String = "?" if _winner_character == null else str(_winner_character.display_name)
	_title_label.text = _format_translation("UI_FINISHER_PLAYING", {"name": winner_name})
	if _payoff_kind == PAYOFF_FREEZE:
		_status_label.text = tr("UI_FINISHER_FREEZE_PAYOFF")
		_effect_label.text = "ICE\nSLIP"
	else:
		_status_label.text = tr("UI_FINISHER_SPEAR_PAYOFF")
		_effect_label.text = "HOOK\nPULL"
	_set_stage_sprite(_best_sprite_path(_winner_character))


func _refresh_style() -> void:
	var stage_style := StyleBoxFlat.new()
	if _payoff_kind == PAYOFF_FREEZE:
		stage_style.bg_color = Color("#0a2d3a")
		stage_style.border_color = Color("#8eeaff")
		_effect_label.add_theme_color_override("font_color", Color("#b9f7ff"))
	else:
		stage_style.bg_color = Color("#32140a")
		stage_style.border_color = Color("#ff8b3d")
		_effect_label.add_theme_color_override("font_color", Color("#ffd08a"))
	stage_style.set_border_width_all(2)
	stage_style.set_corner_radius_all(0)
	_stage_panel.add_theme_stylebox_override("panel", stage_style)


func _play_placeholder_motion() -> void:
	if not is_inside_tree():
		return
	_effect_label.scale = Vector2.ONE
	_stage_panel.position = Vector2.ZERO
	var tween := create_tween()
	if _payoff_kind == PAYOFF_FREEZE:
		tween.tween_property(_stage_panel, "position:x", -4.0 if _loser_side == "left" else 4.0, 0.10)
		tween.tween_property(_stage_panel, "position:x", 5.0 if _loser_side == "left" else -5.0, 0.12)
		tween.tween_property(_stage_panel, "position:x", 0.0, 0.16)
	else:
		tween.tween_property(_effect_label, "scale", Vector2(1.16, 1.16), 0.12)
		tween.tween_property(_effect_label, "scale", Vector2.ONE, 0.16)


func _on_timer_timeout() -> void:
	if not _playing:
		return
	_playing = false
	visible = false
	finished.emit()


func _payoff_kind_for(character) -> String:
	if character != null and character.ability_id == "freeze_board":
		return PAYOFF_FREEZE
	return PAYOFF_SPEAR


func _best_sprite_path(character) -> String:
	if character == null:
		return ""
	for key: String in ["finisher_impact", "finisher_setup", "finisher_aftermath"]:
		var path := str(character.sprite_refs.get(key, ""))
		if not path.is_empty() and (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
			return path
	return ""


func _set_stage_sprite(path: String) -> void:
	_sprite_path = path
	if path.is_empty():
		_effect_texture.texture = null
		_effect_texture.visible = false
		_effect_label.visible = true
		return

	var texture := _load_texture(path)
	_effect_texture.texture = texture
	_effect_texture.visible = texture != null
	_effect_label.visible = texture == null


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load(path) != OK:
		return null
	return ImageTexture.create_from_image(image)


func _format_translation(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text
