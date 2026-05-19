class_name FinisherScene
extends PanelContainer

## Post-match payoff-слой для успешного Fractality.
## Пока рисует code-driven placeholder, который позже заменится sprite/audio ассетами.

signal finished()

const PAYOFF_FREEZE := "freeze"
const PAYOFF_SPEAR := "spear"
## Трёхфазный payoff: замах → удар → реакция жертвы.
const PHASE_WINDUP := 0.9
const PHASE_IMPACT := 0.55
const PHASE_AFTERMATH := 2.25
const DEFAULT_DURATION := PHASE_WINDUP + PHASE_IMPACT + PHASE_AFTERMATH

var _title_label: Label
var _status_label: Label
var _stage_panel: PanelContainer
var _effect_label: Label
var _effect_texture: TextureRect
var _winner_panel: PanelContainer
var _loser_panel: PanelContainer
var _winner_texture: TextureRect
var _loser_texture: TextureRect
var _winner_fallback: Label
var _loser_fallback: Label
var _winner_label: Label
var _loser_label: Label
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
	_play_finisher_sequence()

	if is_inside_tree():
		var timer := get_tree().create_timer(DEFAULT_DURATION)
		timer.timeout.connect(_on_timer_timeout)


func get_total_duration() -> float:
	return DEFAULT_DURATION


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
	z_index = 800
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.018, 0.026, 0.84)
	style.border_color = Color("#f7f1de")
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_top", 42)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_bottom", 86)
	add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 10)
	margin.add_child(stack)

	_title_label = _make_label("", 23)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_title_label)

	var arena := HBoxContainer.new()
	arena.alignment = BoxContainer.ALIGNMENT_CENTER
	arena.add_theme_constant_override("separation", 18)
	stack.add_child(arena)

	_winner_panel = _make_character_card()
	arena.add_child(_winner_panel)

	_stage_panel = PanelContainer.new()
	_stage_panel.custom_minimum_size = Vector2(230, 142)
	_stage_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	arena.add_child(_stage_panel)

	var stage_margin := MarginContainer.new()
	stage_margin.add_theme_constant_override("margin_left", 10)
	stage_margin.add_theme_constant_override("margin_top", 10)
	stage_margin.add_theme_constant_override("margin_right", 10)
	stage_margin.add_theme_constant_override("margin_bottom", 10)
	_stage_panel.add_child(stage_margin)

	var effect_stack := Control.new()
	effect_stack.custom_minimum_size = Vector2(210, 122)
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

	_loser_panel = _make_character_card()
	arena.add_child(_loser_panel)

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


func _make_character_card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(150, 174)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.88)
	style.border_color = Color("#4a5264")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 7)
	margin.add_child(stack)

	var portrait_stack := Control.new()
	portrait_stack.custom_minimum_size = Vector2(118, 118)
	portrait_stack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(portrait_stack)

	var texture := TextureRect.new()
	texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_stack.add_child(texture)

	var fallback := _make_label("?", 26)
	fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait_stack.add_child(fallback)

	var name_label := _make_label("", 13)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(name_label)

	if _winner_panel == null:
		_winner_texture = texture
		_winner_fallback = fallback
		_winner_label = name_label
	else:
		_loser_texture = texture
		_loser_fallback = fallback
		_loser_label = name_label

	return panel


func _refresh_texts() -> void:
	var winner_name: String = "?" if _winner_character == null else str(_winner_character.display_name)
	var loser_name: String = "?" if _loser_character == null else str(_loser_character.display_name)
	_title_label.text = _format_translation("UI_FINISHER_PLAYING", {"name": winner_name})
	_winner_label.text = winner_name
	_loser_label.text = loser_name
	if _payoff_kind == PAYOFF_FREEZE:
		_status_label.text = tr("UI_FINISHER_FREEZE_PAYOFF")
		_effect_label.text = "ICE\nSLIP"
	else:
		_status_label.text = tr("UI_FINISHER_SPEAR_PAYOFF")
		_effect_label.text = "HOOK\nPULL"
	_set_stage_sprite(_best_sprite_path(_winner_character))
	_set_character_texture(_winner_texture, _winner_fallback, _best_character_image_path(_winner_character))
	_set_character_texture(_loser_texture, _loser_fallback, _best_character_image_path(_loser_character))


func _refresh_style() -> void:
	var stage_style := StyleBoxFlat.new()
	var winner_style := StyleBoxFlat.new()
	var loser_style := StyleBoxFlat.new()
	var winner_color := _character_color(_winner_character)
	var loser_color := _character_color(_loser_character)

	winner_style.bg_color = winner_color.darkened(0.82)
	winner_style.border_color = winner_color
	winner_style.set_border_width_all(2)
	winner_style.set_corner_radius_all(0)
	_winner_panel.add_theme_stylebox_override("panel", winner_style)

	loser_style.bg_color = loser_color.darkened(0.9)
	loser_style.border_color = loser_color.darkened(0.25)
	loser_style.set_border_width_all(2)
	loser_style.set_corner_radius_all(0)
	_loser_panel.add_theme_stylebox_override("panel", loser_style)

	if _payoff_kind == PAYOFF_FREEZE:
		stage_style.bg_color = Color(0.035, 0.16, 0.22, 0.95)
		stage_style.border_color = Color("#8eeaff")
		_effect_label.add_theme_color_override("font_color", Color("#b9f7ff"))
	else:
		stage_style.bg_color = Color(0.24, 0.09, 0.035, 0.95)
		stage_style.border_color = Color("#ff8b3d")
		_effect_label.add_theme_color_override("font_color", Color("#ffd08a"))
	stage_style.set_border_width_all(2)
	stage_style.set_corner_radius_all(0)
	_stage_panel.add_theme_stylebox_override("panel", stage_style)


## Трёхфазная payoff-анимация. Даже на placeholder-панелях замах→удар→реакция
## читается как полноценная расправа, а не мгновенный «моргнул-пропустил».
func _play_finisher_sequence() -> void:
	if not is_inside_tree():
		return
	_winner_panel.scale = Vector2.ONE
	_winner_panel.rotation = 0.0
	_winner_panel.pivot_offset = _winner_panel.size * 0.5
	_loser_panel.scale = Vector2.ONE
	_loser_panel.rotation = 0.0
	_loser_panel.position = Vector2.ZERO
	_loser_panel.pivot_offset = _loser_panel.size * 0.5
	_stage_panel.position = Vector2.ZERO
	_effect_label.scale = Vector2(0.5, 0.5)

	var tween := create_tween()

	# Фаза 1 — замах: победитель наклоняется, эффект разгорается.
	tween.tween_property(_winner_panel, "scale", Vector2(1.07, 1.07), PHASE_WINDUP * 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_effect_label, "scale", Vector2(0.95, 0.95), PHASE_WINDUP * 0.7) \
		.set_trans(Tween.TRANS_SINE)
	tween.tween_interval(PHASE_WINDUP * 0.3)

	# Фаза 2 — удар: резкий пик и тряска сцены.
	if _payoff_kind == PAYOFF_FREEZE:
		tween.tween_property(_effect_label, "scale", Vector2(1.45, 1.45), PHASE_IMPACT * 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(_winner_panel, "scale", Vector2(1.22, 1.22), PHASE_IMPACT * 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(_effect_label, "scale", Vector2(1.4, 1.4), PHASE_IMPACT * 0.4)
	tween.parallel().tween_property(_stage_panel, "position", Vector2(7.0, 0.0), PHASE_IMPACT * 0.2)
	tween.tween_property(_stage_panel, "position", Vector2.ZERO, PHASE_IMPACT * 0.4) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_effect_label, "scale", Vector2(1.1, 1.1), PHASE_IMPACT * 0.4)

	# Фаза 3 — реакция жертвы: каток/рывок и оседание.
	if _payoff_kind == PAYOFF_FREEZE:
		tween.tween_property(_loser_panel, "rotation", deg_to_rad(-8.0), PHASE_AFTERMATH * 0.16)
		tween.tween_property(_loser_panel, "rotation", deg_to_rad(24.0), PHASE_AFTERMATH * 0.34) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(_loser_panel, "position", Vector2(0.0, 20.0), PHASE_AFTERMATH * 0.34)
		tween.tween_property(_loser_panel, "rotation", deg_to_rad(18.0), PHASE_AFTERMATH * 0.2) \
			.set_trans(Tween.TRANS_SINE)
	else:
		tween.tween_property(_loser_panel, "position", Vector2(-30.0, 0.0), PHASE_AFTERMATH * 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(_loser_panel, "rotation", deg_to_rad(16.0), PHASE_AFTERMATH * 0.22)
		tween.parallel().tween_property(_winner_panel, "scale", Vector2.ONE, PHASE_AFTERMATH * 0.22)
		tween.tween_property(_loser_panel, "position", Vector2(-22.0, 6.0), PHASE_AFTERMATH * 0.3) \
			.set_trans(Tween.TRANS_SINE)


func _on_timer_timeout() -> void:
	if not _playing:
		return
	_playing = false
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


func _best_character_image_path(character) -> String:
	if character == null:
		return ""
	for key: String in ["portrait", "win_plain", "active_turn", "idle"]:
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


func _set_character_texture(texture_rect: TextureRect, fallback: Label, path: String) -> void:
	if texture_rect == null or fallback == null:
		return
	if path.is_empty():
		texture_rect.texture = null
		texture_rect.visible = false
		fallback.visible = true
		return

	var texture := _load_texture(path)
	texture_rect.texture = texture
	texture_rect.visible = texture != null
	fallback.visible = texture == null


func _character_color(character) -> Color:
	if character == null:
		return Color("#f7f1de")
	return character.color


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
