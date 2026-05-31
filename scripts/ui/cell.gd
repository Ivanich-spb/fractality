class_name Cell
extends Button

## Кликабельная клетка малой доски.
## Не знает игровых правил, только эмитит выбранные индексы.

signal cell_selected(board_idx: int, cell_idx: int)

const EMPTY := 0
const PLAYER1 := 1
const PLAYER2 := 2
const MarkViewScript := preload("res://scripts/ui/mark_view.gd")

var board_idx: int = -1
var cell_idx: int = -1
var cell_owner: int = EMPTY
var _mark_feedback_played: bool = false
var _mark_view
var _fractality_mode: bool = false
var _fractality_targeted: bool = false
var _fractality_marked: bool = false
var _timer_filled: bool = false
var _ability_target_kind: String = ""
var _ability_targeted: bool = false
var _ability_feedback_kind: String = ""
var _last_ability_feedback_kind: String = ""


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(28, 28)
	_ensure_mark_view()
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)
	_refresh_visual()


func setup(new_board_idx: int, new_cell_idx: int) -> void:
	board_idx = new_board_idx
	cell_idx = new_cell_idx
	_refresh_visual()


func reset_cell() -> void:
	cell_owner = EMPTY
	_mark_feedback_played = false
	_fractality_mode = false
	_fractality_targeted = false
	_fractality_marked = false
	_timer_filled = false
	_ability_target_kind = ""
	_ability_targeted = false
	_ability_feedback_kind = ""
	_last_ability_feedback_kind = ""
	disabled = false
	text = ""
	_ensure_mark_view()
	_mark_view.visible = false
	_refresh_visual()


func set_cell_owner(player: int, character = null) -> void:
	_ensure_mark_view()
	_fractality_mode = false
	_fractality_targeted = false
	_fractality_marked = false
	_timer_filled = false
	_ability_target_kind = ""
	_ability_targeted = false
	# _ability_feedback_kind НЕ сбрасываем: lightning/soul-вспышка должна пережить
	# перерисовку доски после очистки клетки (иначе молния гаснет в том же кадре).
	cell_owner = player
	disabled = player != EMPTY
	match player:
		PLAYER1:
			text = ""
			_mark_view.configure(player, character, "X")
			_mark_view.visible = true
		PLAYER2:
			text = ""
			_mark_view.configure(player, character, "O")
			_mark_view.visible = true
		_:
			text = ""
			_mark_view.visible = false
	_refresh_visual()


func set_fractality_state(targeted: bool, marked: bool, player: int, character = null,
		timer_filled := false) -> void:
	_ensure_mark_view()
	_fractality_mode = true
	_fractality_targeted = targeted
	_fractality_marked = marked
	_timer_filled = timer_filled
	disabled = false
	text = ""
	if marked:
		_mark_view.configure(player, character, "X" if player == PLAYER1 else "O")
		_mark_view.visible = true
	else:
		_mark_view.visible = false
	_refresh_visual()


func clear_fractality_state() -> void:
	_fractality_mode = false
	_fractality_targeted = false
	_fractality_marked = false
	_timer_filled = false
	_refresh_visual()


func set_ability_target_state(kind: String, targeted: bool) -> void:
	if _fractality_mode:
		return
	_ability_target_kind = kind if targeted else ""
	_ability_targeted = targeted
	disabled = cell_owner != EMPTY and not targeted
	_refresh_visual()


func play_mark_feedback() -> void:
	_mark_feedback_played = true
	if _mark_view != null and _mark_view.visible:
		_mark_view.play_pop()
	pivot_offset = size * 0.5
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.18, 1.18), 0.07)
	tween.parallel().tween_property(self, "modulate", Color("#ffffff"), 0.07)
	tween.tween_property(self, "scale", Vector2.ONE, 0.10)
	tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.10)


func play_ability_feedback(kind: String) -> void:
	if not ["lightning", "soul"].has(kind):
		return
	_ability_feedback_kind = kind
	_last_ability_feedback_kind = kind
	_refresh_visual()
	pivot_offset = size * 0.5
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.12, 1.12), 0.08)
	tween.parallel().tween_property(self, "modulate", Color("#ffffff"), 0.08)
	tween.tween_property(self, "scale", Vector2.ONE, 0.14)
	tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.14)
	# Молния держит жёлтую подсветку всего ряда заметно дольше, чем мгновенный pop.
	var hold := 0.75 if kind == "lightning" else 0.0
	if hold > 0.0:
		tween.tween_interval(hold)
	tween.tween_callback(_clear_ability_feedback)


func was_mark_feedback_played() -> bool:
	return _mark_feedback_played


func get_last_ability_feedback_kind_for_test() -> String:
	return _last_ability_feedback_kind


func get_active_ability_feedback_kind_for_test() -> String:
	return _ability_feedback_kind


func get_mark_style_for_test() -> String:
	_ensure_mark_view()
	return _mark_view.get_mark_style() if _mark_view.visible else ""


func has_sprite_mark_for_test() -> bool:
	_ensure_mark_view()
	return _mark_view.has_sprite_mark() if _mark_view.visible else false


func get_mark_sprite_path_for_test() -> String:
	_ensure_mark_view()
	return _mark_view.get_sprite_path_for_test() if _mark_view.visible else ""


func get_ability_target_kind_for_test() -> String:
	return _ability_target_kind if _ability_targeted else ""


func is_timer_filled_for_test() -> bool:
	return _timer_filled


## Левый (global_col 0) или правый (global_col 8) крайний столбец поля 9×9.
func _is_edge_timer_column() -> bool:
	var global_col := (board_idx % 3) * 3 + (cell_idx % 3)
	return global_col == 0 or global_col == 8


func try_select() -> bool:
	if _fractality_mode:
		# Крайние столбцы — визуальный таймер, не кликаются как цели Fractality.
		if _is_edge_timer_column():
			return false
		cell_selected.emit(board_idx, cell_idx)
		return true
	if _ability_targeted:
		cell_selected.emit(board_idx, cell_idx)
		return true
	if disabled or cell_owner != EMPTY:
		return false

	cell_selected.emit(board_idx, cell_idx)
	return true


func _on_pressed() -> void:
	try_select()


func _clear_ability_feedback() -> void:
	_ability_feedback_kind = ""
	_refresh_visual()


func _ensure_mark_view() -> void:
	if _mark_view != null:
		return
	_mark_view = MarkViewScript.new()
	_mark_view.name = "MarkView"
	_mark_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark_view.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_mark_view.grow_vertical = Control.GROW_DIRECTION_BOTH
	_mark_view.z_index = 20
	_mark_view.visible = false
	add_child(_mark_view)


func _refresh_visual() -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = _normal_bg_color()
	normal.border_color = _normal_border_color()
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(0)

	var hover := normal.duplicate()
	hover.bg_color = Color("#202434")
	hover.border_color = Color("#6b7280")

	var pressed_style := normal.duplicate()
	pressed_style.bg_color = Color("#0f1118")

	var disabled_style := normal.duplicate()
	disabled_style.bg_color = Color("#24212a") if cell_owner == PLAYER1 else Color("#18252a")
	disabled_style.border_color = Color("#4b5563")

	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressed_style)
	add_theme_stylebox_override("disabled", disabled_style)
	add_theme_color_override("font_color", Color("#f7f1de"))
	add_theme_color_override("font_disabled_color", _owner_color())
	add_theme_font_size_override("font_size", 22)


func _owner_color() -> Color:
	match cell_owner:
		PLAYER1:
			return Color("#ff5a3d")
		PLAYER2:
			return Color("#4dd8ff")
		_:
			return Color("#f7f1de")


func _normal_bg_color() -> Color:
	if _timer_filled:
		return Color("#ff7a3d")
	if _ability_feedback_kind == "lightning":
		return Color("#26320e")
	if _ability_feedback_kind == "soul":
		return Color("#173220")
	if _fractality_marked:
		return Color("#221a12")
	if _fractality_targeted:
		return Color("#2b2610")
	if _fractality_mode:
		return Color("#090c12")
	if _ability_targeted and _ability_target_kind == "line":
		return Color("#102833")
	if _ability_targeted and _ability_target_kind == "erase":
		return Color("#24152c")
	return Color("#161820")


func _normal_border_color() -> Color:
	if _timer_filled:
		return Color("#ffd9a0")
	if _ability_feedback_kind == "lightning":
		return Color("#fff16a")
	if _ability_feedback_kind == "soul":
		return Color("#75ffad")
	if _fractality_marked:
		return Color("#f6c453")
	if _fractality_targeted:
		return Color("#ffe071")
	if _fractality_mode:
		return Color("#1d2430")
	if _ability_targeted and _ability_target_kind == "line":
		return Color("#7ce7ff")
	if _ability_targeted and _ability_target_kind == "erase":
		return Color("#c084fc")
	return Color("#343849")
