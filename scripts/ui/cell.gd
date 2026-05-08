class_name Cell
extends Button

## Кликабельная клетка малой доски.
## Не знает игровых правил, только эмитит выбранные индексы.

signal cell_selected(board_idx: int, cell_idx: int)

const EMPTY := 0
const PLAYER1 := 1
const PLAYER2 := 2

var board_idx: int = -1
var cell_idx: int = -1
var cell_owner: int = EMPTY
var _mark_feedback_played: bool = false


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(26, 26)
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
	disabled = false
	text = ""
	_refresh_visual()


func set_cell_owner(player: int) -> void:
	cell_owner = player
	disabled = player != EMPTY
	match player:
		PLAYER1:
			text = "X"
		PLAYER2:
			text = "O"
		_:
			text = ""
	_refresh_visual()


func play_mark_feedback() -> void:
	_mark_feedback_played = true
	pivot_offset = size * 0.5
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.18, 1.18), 0.07)
	tween.parallel().tween_property(self, "modulate", Color("#ffffff"), 0.07)
	tween.tween_property(self, "scale", Vector2.ONE, 0.10)
	tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.10)


func was_mark_feedback_played() -> bool:
	return _mark_feedback_played


func try_select() -> bool:
	if disabled or cell_owner != EMPTY:
		return false

	cell_selected.emit(board_idx, cell_idx)
	return true


func _on_pressed() -> void:
	try_select()


func _refresh_visual() -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#161820")
	normal.border_color = Color("#343849")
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
	add_theme_font_size_override("font_size", 16)


func _owner_color() -> Color:
	match cell_owner:
		PLAYER1:
			return Color("#ff5a3d")
		PLAYER2:
			return Color("#4dd8ff")
		_:
			return Color("#f7f1de")
