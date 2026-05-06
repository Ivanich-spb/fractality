class_name GameScreen
extends Control

## Главный экран Phase 1.
## Держит локальный GameState и связывает его сигналы с UI.

const GameStateScript := preload("res://scripts/core/game_state.gd")
const MetaBoardScene := preload("res://scenes/game/meta_board.tscn")
const HUDScene := preload("res://scenes/ui/hud.tscn")

var game_state: Node
var meta_board: GridContainer
var hud: PanelContainer


func _ready() -> void:
	_ensure_layout()
	_ensure_game_state()
	_connect_game_state_signals()
	start_new_game()


func start_new_game() -> void:
	_ensure_game_state()
	game_state.start_game(GameStateScript.Mode.PVP)
	_refresh_ui()


func restart_game() -> void:
	start_new_game()


func handle_cell_selected(board_idx: int, cell_idx: int) -> bool:
	_ensure_game_state()
	return game_state.make_move(board_idx, cell_idx)


func _ensure_layout() -> void:
	if meta_board != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 12)
	root_margin.add_theme_constant_override("margin_top", 10)
	root_margin.add_theme_constant_override("margin_right", 12)
	root_margin.add_theme_constant_override("margin_bottom", 10)
	add_child(root_margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	root_margin.add_child(layout)

	hud = HUDScene.instantiate()
	hud.restart_requested.connect(restart_game)
	layout.add_child(hud)

	var board_wrap := CenterContainer.new()
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(board_wrap)

	meta_board = MetaBoardScene.instantiate()
	meta_board.cell_selected.connect(handle_cell_selected)
	board_wrap.add_child(meta_board)


func _ensure_game_state() -> void:
	if game_state != null:
		return

	game_state = GameStateScript.new()
	add_child(game_state)


func _connect_game_state_signals() -> void:
	if not game_state.move_made.is_connected(_on_move_made):
		game_state.move_made.connect(_on_move_made)
	if not game_state.board_won.is_connected(_on_board_won):
		game_state.board_won.connect(_on_board_won)
	if not game_state.game_won.is_connected(_on_game_won):
		game_state.game_won.connect(_on_game_won)
	if not game_state.game_draw.is_connected(_on_game_draw):
		game_state.game_draw.connect(_on_game_draw)
	if not game_state.active_board_changed.is_connected(_on_active_board_changed):
		game_state.active_board_changed.connect(_on_active_board_changed)
	if not game_state.turn_changed.is_connected(_on_turn_changed):
		game_state.turn_changed.connect(_on_turn_changed)


func _refresh_ui() -> void:
	meta_board.refresh_from_game_state(game_state)
	hud.update_turn(game_state.current_player)
	hud.update_active_board(game_state.active_board)
	if game_state.game_active:
		hud.reset_status()
	elif game_state.game_won_by != BoardLogic.EMPTY:
		hud.show_winner(game_state.game_won_by)


func _on_move_made(_board_idx: int, _cell_idx: int, _player: int) -> void:
	_refresh_ui()


func _on_board_won(_board_idx: int, _player: int) -> void:
	_refresh_ui()


func _on_game_won(player: int) -> void:
	_refresh_ui()
	hud.show_winner(player)


func _on_game_draw() -> void:
	_refresh_ui()
	hud.show_draw()


func _on_active_board_changed(_board_idx: int) -> void:
	_refresh_ui()


func _on_turn_changed(_player: int) -> void:
	_refresh_ui()
