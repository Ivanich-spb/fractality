class_name Board
extends PanelContainer

## Визуальная малая доска 3x3.
## Делегирует клики наверх и хранит только отображаемое состояние.

signal cell_selected(board_idx: int, cell_idx: int)

const EMPTY := 0
const PLAYER1 := 1
const PLAYER2 := 2
const CellScene := preload("res://scenes/game/cell.tscn")

var board_idx: int = -1
var winner_player: int = EMPTY
var cells: Array[Button] = []

var _active_highlighted: bool = false
var _access_state: String = "normal"
var _feedback_kind: String = ""
var _last_feedback_kind: String = ""
var _grid: GridContainer
var _winner_badge: Label


func _ready() -> void:
	_ensure_layout()
	_refresh_style()


func setup(new_board_idx: int) -> void:
	board_idx = new_board_idx
	_ensure_layout()
	for i: int in cells.size():
		cells[i].setup(board_idx, i)


func reset_board() -> void:
	winner_player = EMPTY
	_feedback_kind = ""
	_last_feedback_kind = ""
	_ensure_layout()
	_winner_badge.text = ""
	_winner_badge.visible = false
	for cell: Button in cells:
		cell.reset_cell()
	set_active_highlight(false)
	set_access_state("normal")


func set_cell_owner(cell_idx: int, player: int) -> void:
	_ensure_layout()
	if cell_idx < 0 or cell_idx >= cells.size():
		return
	cells[cell_idx].set_cell_owner(player)


func mark_winner(player: int) -> void:
	winner_player = player
	_ensure_layout()
	_winner_badge.text = _player_label(player)
	_winner_badge.visible = player != EMPTY
	for cell: Button in cells:
		cell.disabled = player != EMPTY
	_refresh_style()


func set_active_highlight(active: bool) -> void:
	_active_highlighted = active
	_refresh_style()


func set_access_state(state: String) -> void:
	if not ["normal", "dimmed", "targetable", "frozen"].has(state):
		state = "normal"
	_access_state = state
	_refresh_style()


func play_access_feedback(kind: String) -> void:
	if not ["active", "freeze", "spear"].has(kind):
		return
	_feedback_kind = kind
	_last_feedback_kind = kind
	_refresh_style()
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color("#ffffff"), 0.06)
	tween.tween_property(self, "modulate", Color.WHITE, 0.14)
	tween.tween_callback(_clear_access_feedback)


func is_active_highlighted() -> bool:
	return _active_highlighted


func get_access_state() -> String:
	return _access_state


func get_last_feedback_kind() -> String:
	return _last_feedback_kind


func has_winner_badge() -> bool:
	_ensure_layout()
	return _winner_badge.visible and not _winner_badge.text.is_empty()


func get_cell(cell_idx: int) -> Button:
	_ensure_layout()
	return cells[cell_idx]


func _ensure_layout() -> void:
	if _grid != null:
		return

	custom_minimum_size = Vector2(92, 92)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	add_child(margin)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	margin.add_child(stack)

	_winner_badge = Label.new()
	_winner_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_winner_badge.custom_minimum_size = Vector2(0, 14)
	_winner_badge.visible = false
	_winner_badge.add_theme_font_size_override("font_size", 10)
	stack.add_child(_winner_badge)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 2)
	_grid.add_theme_constant_override("v_separation", 2)
	stack.add_child(_grid)

	for i: int in 9:
		var cell: Button = CellScene.instantiate()
		cell.setup(board_idx, i)
		cell.cell_selected.connect(_on_cell_selected)
		cells.append(cell)
		_grid.add_child(cell)


func _on_cell_selected(selected_board_idx: int, selected_cell_idx: int) -> void:
	cell_selected.emit(selected_board_idx, selected_cell_idx)


func _clear_access_feedback() -> void:
	_feedback_kind = ""
	_refresh_style()


func _refresh_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = _state_bg_color()
	style.border_color = _state_border_color()
	style.set_border_width_all(2 if _active_highlighted or _access_state == "targetable" else 1)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	if _winner_badge != null:
		_winner_badge.add_theme_color_override("font_color", _player_color(winner_player))


func _state_bg_color() -> Color:
	match _access_state:
		"dimmed":
			return Color("#070a10")
		"frozen":
			return Color("#0d1c2b")
		"targetable":
			return Color("#102116")
		_:
			return Color("#10131b")


func _state_border_color() -> Color:
	match _feedback_kind:
		"active":
			return Color("#fff1a8")
		"freeze":
			return Color("#8af0ff")
		"spear":
			return Color("#ff7b32")
	if _active_highlighted:
		return Color("#f6c453")
	match _access_state:
		"dimmed":
			return Color("#151a24")
		"frozen":
			return Color("#4dd8ff")
		"targetable":
			return Color("#6ee785")
		_:
			return Color("#2d3342")


func _player_label(player: int) -> String:
	match player:
		PLAYER1:
			return "X"
		PLAYER2:
			return "O"
		_:
			return ""


func _player_color(player: int) -> Color:
	match player:
		PLAYER1:
			return Color("#ff5a3d")
		PLAYER2:
			return Color("#4dd8ff")
		_:
			return Color("#f7f1de")
