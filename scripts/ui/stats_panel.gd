class_name StatsPanel
extends PanelContainer

## Простой оверлей со статами игрока. Читает ProfileStore (autoload или injected),
## рендерит i18n-метки. Полу-прозрачный фон, кнопка Close.

signal close_requested

const PLAYER1_CHARACTER := preload("res://resources/characters/scorpion.tres")
const PLAYER2_CHARACTER := preload("res://resources/characters/sub_zero.tres")
const RAITHUNDER_CHARACTER := preload("res://resources/characters/raiden.tres")
const SHAWMANCER_CHARACTER := preload("res://resources/characters/shang_tsung.tres")

var profile_store: Node  # nullable; если null — используется /root/ProfileStore.
var character_resources: Array = [
	PLAYER1_CHARACTER, PLAYER2_CHARACTER, RAITHUNDER_CHARACTER, SHAWMANCER_CHARACTER
]

var _summary_label: Label
var _close_button: Button
var _title_label: Label


func _ready() -> void:
	_ensure_layout()
	refresh()


func refresh() -> void:
	_ensure_layout()
	var store := _resolve_store()
	if store == null:
		_summary_label.text = ""
		return

	_title_label.text = tr("STATS_TITLE")
	_close_button.text = tr("STATS_CLOSE")

	var lines: Array[String] = []
	lines.append(_format("STATS_MATCHES_PLAYED",
		{"matches": int(store.get_value("stats", "matches_played", 0))}))
	lines.append(_format("STATS_WINS",
		{"wins": int(store.get_value("stats", "wins", 0))}))
	lines.append(_format("STATS_LOSSES",
		{"losses": int(store.get_value("stats", "losses", 0))}))
	lines.append(_format("STATS_DRAWS",
		{"draws": int(store.get_value("stats", "draws", 0))}))
	lines.append(_format("STATS_CURRENT_STREAK",
		{"streak": int(store.get_value("stats", "current_streak", 0))}))
	lines.append(_format("STATS_BEST_STREAK",
		{"best": int(store.get_value("stats", "best_streak", 0))}))
	lines.append(_format("STATS_FRACTALITIES",
		{"count": int(store.get_value("stats", "fractality_count", 0))}))

	lines.append("")
	lines.append(tr("STATS_BY_CHARACTER_HEADER"))
	for character in character_resources:
		if character == null:
			continue
		var id: String = str(character.internal_id)
		var matches: int = int(store.get_value("stats_by_character", "%s_matches" % id, 0))
		var wins: int = int(store.get_value("stats_by_character", "%s_wins" % id, 0))
		if matches == 0:
			continue
		lines.append(_format("STATS_CHARACTER_LINE", {
			"name": character.display_name,
			"matches": matches,
			"wins": wins,
		}))

	_summary_label.text = "\n".join(lines)


func get_summary_text_for_test() -> String:
	_ensure_layout()
	return "\n".join([_title_label.text, _summary_label.text])


func request_close_for_test() -> void:
	_ensure_layout()
	_close_button.pressed.emit()


func _resolve_store() -> Node:
	if profile_store != null:
		return profile_store
	return get_node_or_null("/root/ProfileStore")


func _format(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text


func _ensure_layout() -> void:
	if _summary_label != null:
		return

	z_index = 1000
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var overlay_style := StyleBoxFlat.new()
	overlay_style.bg_color = Color(0.02, 0.025, 0.035, 0.55)
	add_theme_stylebox_override("panel", overlay_style)

	var center := CenterContainer.new()
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 360)
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#10131b")
	panel_style.border_color = Color("#f6c453")
	panel_style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_BEGIN
	stack.add_theme_constant_override("separation", 6)
	margin.add_child(stack)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color("#f7f1de"))
	stack.add_child(_title_label)

	_summary_label = Label.new()
	_summary_label.add_theme_font_size_override("font_size", 12)
	_summary_label.add_theme_color_override("font_color", Color("#b9c0d0"))
	stack.add_child(_summary_label)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(actions)

	_close_button = Button.new()
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.custom_minimum_size = Vector2(96, 28)
	_close_button.pressed.connect(func() -> void: close_requested.emit())
	actions.add_child(_close_button)
