class_name FinisherScene
extends PanelContainer

## Post-match payoff: затемнение-виньетка + крупный баннер «FRACTALITY!».
## Сама расправа разыгрывается в боковых PlayerPanel'ях (винер кастует в своей,
## жертва получает в своей); здесь только драматичный акцент по центру.

signal finished()

const PAYOFF_FREEZE := "freeze"
const PAYOFF_SPEAR := "spear"
const PAYOFF_LIGHTNING := "lightning"
const PAYOFF_SOUL := "soul"
## Баннер короче самого каста в панелях: intro-pop → hold → outro-fade.
const INTRO := 0.4
const HOLD := 2.0
const OUTRO := 0.4
const DEFAULT_DURATION := INTRO + HOLD + OUTRO

var _banner_panel: PanelContainer
var _title_label: Label
var _status_label: Label
var _winner_character = null
var _loser_character = null
var _loser_side: String = ""
var _payoff_kind: String = PAYOFF_SPEAR
var _playing: bool = false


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
	modulate = Color(1, 1, 1, 1)
	_refresh_texts()
	_refresh_style()
	_play_banner_motion()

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


func get_banner_text() -> String:
	_ensure_layout()
	return _title_label.text


## Финишер больше не дублирует бойцов карточками — расправа в боковых панелях.
func has_character_cards() -> bool:
	return false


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
	style.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_banner_panel = PanelContainer.new()
	_banner_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_banner_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center.add_child(_banner_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 14)
	_banner_panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 6)
	margin.add_child(stack)

	_title_label = _make_label("", 30)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_title_label)

	_status_label = _make_label("", 13)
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
	_title_label.text = tr("UI_FRACTALITY_BANNER")
	if _payoff_kind == PAYOFF_FREEZE:
		_status_label.text = tr("UI_FINISHER_FREEZE_PAYOFF")
	elif _payoff_kind == PAYOFF_LIGHTNING:
		_status_label.text = tr("UI_FINISHER_LIGHTNING_PAYOFF")
	elif _payoff_kind == PAYOFF_SOUL:
		_status_label.text = tr("UI_FINISHER_SOUL_PAYOFF")
	else:
		_status_label.text = tr("UI_FINISHER_SPEAR_PAYOFF")


func _refresh_style() -> void:
	var accent := _character_color(_winner_character)
	var banner_style := StyleBoxFlat.new()
	banner_style.bg_color = Color(0.02, 0.025, 0.035, 0.92)
	banner_style.border_color = accent
	banner_style.set_border_width_all(3)
	banner_style.set_corner_radius_all(0)
	_banner_panel.add_theme_stylebox_override("panel", banner_style)

	_title_label.add_theme_color_override("font_color", accent.lightened(0.25))
	if _payoff_kind == PAYOFF_FREEZE:
		_status_label.add_theme_color_override("font_color", Color("#b9f7ff"))
	elif _payoff_kind == PAYOFF_LIGHTNING:
		_status_label.add_theme_color_override("font_color", Color("#fff29a"))
	elif _payoff_kind == PAYOFF_SOUL:
		_status_label.add_theme_color_override("font_color", Color("#92ffc3"))
	else:
		_status_label.add_theme_color_override("font_color", Color("#ffd08a"))


func _play_banner_motion() -> void:
	if not is_inside_tree():
		return
	_banner_panel.pivot_offset = _banner_panel.size * 0.5
	_banner_panel.scale = Vector2(0.6, 0.6)

	var tween := create_tween()
	tween.tween_property(_banner_panel, "scale", Vector2(1.12, 1.12), INTRO * 0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_banner_panel, "scale", Vector2.ONE, INTRO * 0.4) \
		.set_trans(Tween.TRANS_SINE)
	tween.tween_interval(HOLD)
	tween.tween_property(self, "modulate:a", 0.0, OUTRO)


func _on_timer_timeout() -> void:
	if not _playing:
		return
	_playing = false
	finished.emit()


func _payoff_kind_for(character) -> String:
	if character == null:
		return PAYOFF_SPEAR
	match character.ability_id:
		"freeze_board":
			return PAYOFF_FREEZE
		"clear_horizontal_line":
			return PAYOFF_LIGHTNING
		"erase_symbol":
			return PAYOFF_SOUL
	return PAYOFF_SPEAR


func _character_color(character) -> Color:
	if character == null:
		return Color("#f7f1de")
	return character.color
