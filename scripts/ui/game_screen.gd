class_name GameScreen
extends Control

## Главный экран Phase 1.
## Держит локальный GameState и связывает его сигналы с UI.

signal menu_requested()

const GameStateScript := preload("res://scripts/core/game_state.gd")
const AIPlayerScript := preload("res://scripts/core/ai_player.gd")
const MetaBoardScene := preload("res://scenes/game/meta_board.tscn")
const HUDScene := preload("res://scenes/ui/hud.tscn")
const PlayerPanelScene := preload("res://scenes/ui/player_panel.tscn")
const FinisherScene := preload("res://scenes/ui/finisher_scene.tscn")
const DrawScene := preload("res://scenes/ui/draw_scene.tscn")

const UI_STATE_NORMAL := "normal"
const UI_STATE_ABILITY_TARGETING := "ability_targeting"
const UI_STATE_FRACTALITY_FINISHER := "fractality_finisher"
const UI_STATE_FINISHER_PLAYING := "finisher_playing"
const UI_STATE_MATCH_ENDED := "match_ended"
const FRACTALITY_CONTROL_HUMAN := "human"
const FRACTALITY_CONTROL_AI_AUTO := "ai_auto"
const FRACTALITY_TIME_LIMIT := 5.0
const FRACTALITY_TARGET_COUNT := 8

var initial_mode: int = GameStateScript.Mode.PVP
var initial_ai_difficulty: int = AIPlayerScript.Difficulty.MEDIUM
var game_state: Node
var meta_board: GridContainer
var hud: PanelContainer
var player1_panel: PanelContainer
var player2_panel: PanelContainer
var finisher_scene: PanelContainer
var draw_scene: PanelContainer
var result_overlay: PanelContainer
var ability_targeting: bool = false
var current_mode: int = GameStateScript.Mode.PVP
var ai_difficulty: int = AIPlayerScript.Difficulty.MEDIUM
var ai_fractality_click_delay: float = 0.3
var ai_thinking: bool = false
var _sticky_hint_key: String = ""
var _sticky_hint_values: Dictionary = {}
var _ui_state: String = UI_STATE_NORMAL
var _fractality_sequence: Array[int] = []
var _fractality_step: int = 0
var _fractality_winner: int = BoardLogic.EMPTY
var _fractality_targets: Array[Vector2i] = []
var _fractality_clicked: Array[Vector2i] = []
var _fractality_remaining: float = FRACTALITY_TIME_LIMIT
var _fractality_started_msec: int = 0
var _fractality_timer: Timer
var _fractality_control_mode: String = FRACTALITY_CONTROL_HUMAN
var _fractality_run_id: int = 0
var _match_run_id: int = 0
var _finisher_match_run_id: int = -1
var _ai_fractality_forced_result: int = -1
var _last_freeze_user_player: int = BoardLogic.EMPTY
var _last_freeze_board_idx: int = -1
var _result_fractality_success: bool = false
var _center_banner: PanelContainer
var _center_banner_label: Label
var _center_banner_timer: Timer
var _center_banner_key: String = ""
var _center_banner_values: Dictionary = {}
var _result_title_label: Label
var _result_body_label: Label
var _result_restart_button: Button
var _result_menu_button: Button

var _ai_player = AIPlayerScript.new()


func _ready() -> void:
	current_mode = initial_mode
	ai_difficulty = initial_ai_difficulty
	_ensure_layout()
	_ensure_game_state()
	_connect_game_state_signals()
	start_new_game(current_mode)


func start_new_game(game_mode: int = -1) -> void:
	_ensure_game_state()
	if game_mode == -1:
		game_mode = current_mode
	_match_run_id += 1
	current_mode = game_mode
	ability_targeting = false
	ai_thinking = false
	_cancel_fractality()
	_finisher_match_run_id = -1
	_ui_state = UI_STATE_NORMAL
	_fractality_control_mode = FRACTALITY_CONTROL_HUMAN
	_result_fractality_success = false
	_last_freeze_user_player = BoardLogic.EMPTY
	_last_freeze_board_idx = -1
	_clear_sticky_hint()
	_hide_center_banner()
	_hide_payoff_layers()
	game_state.start_game(current_mode)
	_refresh_ui()
	_hide_payoff_layers()


func restart_game() -> void:
	start_new_game(current_mode)


func handle_cell_selected(board_idx: int, cell_idx: int) -> bool:
	_ensure_game_state()
	if is_fractality_active():
		return handle_fractality_cell_selected(board_idx, cell_idx)
	if is_finisher_playing():
		hud.show_hint("UI_FINISHER_PLAYING", {
			"name": _character_display_name(game_state.get_character_for_player(_fractality_winner)),
		})
		return false

	if _is_waiting_for_ai():
		hud.show_hint("UI_HINT_AI_THINKING")
		return false

	if ability_targeting:
		var character = game_state.get_current_character()
		var ability_id: String = "" if character == null else character.ability_id
		var ability_accepted: bool = game_state.use_ability(board_idx)
		if ability_accepted:
			ability_targeting = false
			_ui_state = UI_STATE_NORMAL
			_refresh_ui()
			hud.reset_status()
			hud.show_ability_result(ability_id, board_idx)
		else:
			hud.show_hint("UI_HINT_TARGET_BLOCKED")
		return ability_accepted

	var accepted: bool = game_state.make_move(board_idx, cell_idx)
	if accepted:
		_clear_sticky_hint()
		_queue_ai_turn_if_needed()
	return accepted


func enter_ability_targeting() -> bool:
	_ensure_game_state()
	if _is_waiting_for_ai():
		hud.show_hint("UI_HINT_AI_THINKING")
		return false

	if not game_state.can_current_player_use_ability():
		return false

	ability_targeting = true
	_ui_state = UI_STATE_ABILITY_TARGETING
	_refresh_ui()
	var character = game_state.get_current_character()
	if character != null and character.ability_id == "redirect_target_board":
		hud.show_hint("UI_HINT_SPEAR_TARGET")
	else:
		hud.show_hint("UI_HINT_PICK_TARGET")
	return true


func is_ability_targeting() -> bool:
	return ability_targeting


func is_fractality_active() -> bool:
	return _ui_state == UI_STATE_FRACTALITY_FINISHER


func is_finisher_playing() -> bool:
	return _ui_state == UI_STATE_FINISHER_PLAYING


func set_ai_fractality_forced_result_for_test(success: bool) -> void:
	_ai_fractality_forced_result = 1 if success else 0


func is_ai_fractality_active_for_test() -> bool:
	return is_fractality_active() and _fractality_control_mode == FRACTALITY_CONTROL_AI_AUTO


func handle_fractality_cell_selected(board_idx: int, _cell_idx: int) -> bool:
	if not is_fractality_active():
		return false
	if _fractality_control_mode == FRACTALITY_CONTROL_AI_AUTO:
		_show_fractality_hint()
		return false
	if board_idx < 0 or board_idx > 8 or _cell_idx < 0 or _cell_idx > 8:
		return false

	var point := Vector2i(board_idx, _cell_idx)
	return _accept_fractality_target(point)


func _accept_fractality_target(point: Vector2i) -> bool:
	if not _fractality_targets.has(point) or _fractality_clicked.has(point):
		_finish_fractality(false, "UI_FRACTALITY_WRONG")
		return false

	_fractality_clicked.append(point)
	meta_board.get_board(point.x).get_cell(point.y).set_fractality_state(true, true,
		_fractality_winner, game_state.get_character_for_player(_fractality_winner))
	meta_board.get_board(point.x).get_cell(point.y).play_mark_feedback()
	if _fractality_clicked.size() >= _fractality_targets.size():
		_finish_fractality(true, "UI_FRACTALITY_SUCCESS")
	else:
		_refresh_ui()
		_show_fractality_hint()
	return true


func refresh_for_test() -> void:
	_refresh_ui()


func force_ai_turn_for_test() -> void:
	ai_thinking = true
	_refresh_ui()
	hud.show_hint("UI_HINT_AI_THINKING")


func _ensure_layout() -> void:
	if meta_board != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 12)
	root_margin.add_theme_constant_override("margin_top", 6)
	root_margin.add_theme_constant_override("margin_right", 12)
	root_margin.add_theme_constant_override("margin_bottom", 6)
	add_child(root_margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	root_margin.add_child(layout)

	var versus_row := HBoxContainer.new()
	versus_row.add_theme_constant_override("separation", 8)
	versus_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(versus_row)

	player1_panel = PlayerPanelScene.instantiate()
	versus_row.add_child(player1_panel)

	var board_wrap := CenterContainer.new()
	board_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	versus_row.add_child(board_wrap)

	meta_board = MetaBoardScene.instantiate()
	meta_board.cell_selected.connect(handle_cell_selected)
	board_wrap.add_child(meta_board)

	player2_panel = PlayerPanelScene.instantiate()
	versus_row.add_child(player2_panel)

	hud = HUDScene.instantiate()
	hud.restart_requested.connect(restart_game)
	hud.menu_requested.connect(_on_menu_requested)
	hud.ability_requested.connect(enter_ability_targeting)
	hud.language_selected.connect(_on_language_selected)
	layout.add_child(hud)

	draw_scene = DrawScene.instantiate()
	draw_scene.hide_draw()
	add_child(draw_scene)

	finisher_scene = FinisherScene.instantiate()
	finisher_scene.finished.connect(_on_finisher_finished)
	finisher_scene.hide_finisher()
	add_child(finisher_scene)

	_create_center_banner()
	_create_result_overlay()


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
	if not game_state.ability_used.is_connected(_on_ability_used):
		game_state.ability_used.connect(_on_ability_used)
	if not game_state.ability_state_changed.is_connected(_on_ability_state_changed):
		game_state.ability_state_changed.connect(_on_ability_state_changed)
	if not game_state.move_rejected.is_connected(_on_move_rejected):
		game_state.move_rejected.connect(_on_move_rejected)
	if not game_state.active_board_released.is_connected(_on_active_board_released):
		game_state.active_board_released.connect(_on_active_board_released)

	var localization_manager := get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("locale_changed"):
		if not localization_manager.locale_changed.is_connected(_on_locale_changed):
			localization_manager.locale_changed.connect(_on_locale_changed)


func _refresh_ui() -> void:
	if is_fractality_active():
		meta_board.refresh_fractality_challenge(_fractality_targets, _fractality_clicked,
			_fractality_winner, game_state.get_character_for_player(_fractality_winner))
	else:
		meta_board.refresh_from_game_state(game_state, ability_targeting, [])
	_refresh_player_panels()
	_refresh_result_overlay_texts()
	hud.update_turn(game_state.current_player)
	hud.update_character(game_state.get_current_character())
	hud.update_active_board(game_state.active_board)
	hud.update_ability(game_state.get_current_character(),
		game_state.can_current_player_use_ability() and not _is_waiting_for_ai(), ability_targeting)
	if is_fractality_active():
		_show_fractality_hint()
	elif is_finisher_playing():
		hud.show_hint("UI_FINISHER_PLAYING", {
			"name": _character_display_name(game_state.get_character_for_player(_fractality_winner)),
		})
	elif game_state.game_active:
		if _is_waiting_for_ai():
			hud.show_hint("UI_HINT_AI_THINKING")
		elif ability_targeting:
			var character = game_state.get_current_character()
			if character != null and character.ability_id == "redirect_target_board":
				hud.show_hint("UI_HINT_SPEAR_TARGET")
			else:
				hud.show_hint("UI_HINT_PICK_TARGET")
		elif not _sticky_hint_key.is_empty():
			hud.show_hint(_sticky_hint_key, _sticky_hint_values)
		else:
			hud.reset_status()
	elif _sticky_hint_key == "UI_FRACTALITY_PAYOFF" or _sticky_hint_key == "UI_FRACTALITY_PLAIN_WIN":
		hud.show_hint(_sticky_hint_key, _sticky_hint_values)
	elif game_state.game_won_by != BoardLogic.EMPTY:
		hud.show_winner(game_state.game_won_by)
	elif draw_scene != null and draw_scene.is_showing():
		hud.show_draw()


func get_active_player_panel_for_test() -> PanelContainer:
	return player1_panel if game_state.current_player == BoardLogic.PLAYER1 else player2_panel


func finish_fractality_timeout_for_test() -> void:
	if is_fractality_active():
		_finish_fractality(false, "UI_FRACTALITY_TIMEOUT")


func finish_finisher_for_test() -> void:
	if finisher_scene != null:
		finisher_scene.finish_now_for_test()


func _refresh_player_panels() -> void:
	player1_panel.set_character(game_state.get_character_for_player(BoardLogic.PLAYER1), "X")
	player2_panel.set_character(game_state.get_character_for_player(BoardLogic.PLAYER2), "O")
	if _ui_state == UI_STATE_NORMAL or _ui_state == UI_STATE_ABILITY_TARGETING:
		player1_panel.clear_finisher_state()
		player2_panel.clear_finisher_state()

	player1_panel.set_ai_controlled(false)
	player2_panel.set_ai_controlled(game_state.mode == GameStateScript.Mode.PVE)

	var active_player: int = game_state.current_player
	player1_panel.set_active(game_state.game_active and active_player == BoardLogic.PLAYER1)
	player2_panel.set_active(game_state.game_active and active_player == BoardLogic.PLAYER2)
	player1_panel.set_result_state(game_state.game_won_by == BoardLogic.PLAYER1, not game_state.game_active)
	player2_panel.set_result_state(game_state.game_won_by == BoardLogic.PLAYER2, not game_state.game_active)

	player1_panel.set_ability_state(game_state.game_active
		and game_state.ability_system.can_use_ability(BoardLogic.PLAYER1),
		ability_targeting and active_player == BoardLogic.PLAYER1)
	player2_panel.set_ability_state(game_state.game_active
		and game_state.ability_system.can_use_ability(BoardLogic.PLAYER2),
		ability_targeting and active_player == BoardLogic.PLAYER2)


func _start_fractality(winner: int) -> void:
	_fractality_winner = winner
	_fractality_control_mode = _get_fractality_control_mode(winner)
	_fractality_targets = _generate_fractality_targets()
	_fractality_clicked.clear()
	_fractality_step = 0
	_fractality_remaining = FRACTALITY_TIME_LIMIT
	_fractality_run_id += 1
	var run_id := _fractality_run_id
	var match_run_id := _match_run_id
	_hide_result_overlay()
	if _fractality_targets.is_empty():
		_finish_fractality(false, "")
		return

	_ui_state = UI_STATE_FRACTALITY_FINISHER
	_refresh_ui()
	_show_fractality_hint()
	_play_ui_audio("fractality_prompt")
	_start_fractality_timer()
	if _fractality_control_mode == FRACTALITY_CONTROL_AI_AUTO:
		call_deferred("_run_ai_fractality", run_id, match_run_id)


func _start_fractality_timer() -> void:
	if not is_inside_tree():
		return
	_stop_fractality_timer()
	_fractality_started_msec = Time.get_ticks_msec()
	_fractality_timer = Timer.new()
	_fractality_timer.wait_time = 0.1
	_fractality_timer.one_shot = false
	_fractality_timer.timeout.connect(_on_fractality_tick)
	add_child(_fractality_timer)
	_fractality_timer.start()


func _on_fractality_tick() -> void:
	if not is_fractality_active():
		_stop_fractality_timer()
		return
	var elapsed := float(Time.get_ticks_msec() - _fractality_started_msec) / 1000.0
	_fractality_remaining = max(0.0, FRACTALITY_TIME_LIMIT - elapsed)
	_show_fractality_hint()
	if _fractality_remaining <= 0.0:
		_on_fractality_timeout()


func _on_fractality_timeout() -> void:
	if is_fractality_active():
		_finish_fractality(false, "UI_FRACTALITY_TIMEOUT")


func _finish_fractality(success: bool, hint_key: String) -> void:
	_stop_fractality_timer()
	_fractality_run_id += 1
	_fractality_sequence.clear()
	_fractality_targets.clear()
	_fractality_clicked.clear()
	_fractality_step = 0
	_result_fractality_success = success
	if success:
		_play_ui_audio("fractality_success")
		_start_finisher_payoff()
	else:
		_play_ui_audio("fractality_fail")
		_ui_state = UI_STATE_MATCH_ENDED
		_apply_fractality_outcome(false)


func _cancel_fractality() -> void:
	_fractality_run_id += 1
	_stop_fractality_timer()
	if _ui_state == UI_STATE_FRACTALITY_FINISHER or _ui_state == UI_STATE_FINISHER_PLAYING:
		_ui_state = UI_STATE_MATCH_ENDED
	_fractality_sequence.clear()
	_fractality_targets.clear()
	_fractality_clicked.clear()
	_fractality_step = 0
	_fractality_control_mode = FRACTALITY_CONTROL_HUMAN
	_fractality_winner = BoardLogic.EMPTY
	_finisher_match_run_id = -1
	if finisher_scene != null:
		finisher_scene.hide_finisher()


func _start_finisher_payoff() -> void:
	var winner: int = game_state.game_won_by
	var loser: int = BoardLogic.PLAYER2 if winner == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
	var winner_character = game_state.get_character_for_player(winner)
	var loser_character = game_state.get_character_for_player(loser)
	var finisher_kind: String = _fractality_kind_for_player(winner)
	var winner_panel = _panel_for_player(winner)
	var loser_panel = _panel_for_player(loser)

	_ui_state = UI_STATE_FINISHER_PLAYING
	_finisher_match_run_id = _match_run_id
	_set_sticky_hint("UI_FINISHER_PLAYING", {
		"name": _character_display_name(winner_character),
	})
	_refresh_ui()
	winner_panel.set_finisher_state("winner", finisher_kind)
	loser_panel.set_finisher_state("loser", finisher_kind)
	finisher_scene.play_finisher(winner_character, loser_character, _side_for_player(loser))
	_play_finisher_audio(winner_character, "finisher_impact")
	_play_finisher_audio(winner_character, "finisher_victim_meow")
	hud.show_hint("UI_FINISHER_PLAYING", {
		"name": _character_display_name(winner_character),
	})


func _apply_fractality_outcome(success: bool) -> void:
	var winner: int = game_state.game_won_by
	var loser: int = BoardLogic.PLAYER2 if winner == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
	var winner_character = game_state.get_character_for_player(winner)
	var finisher_kind: String = _fractality_kind_for_player(winner)
	var winner_panel = _panel_for_player(winner)
	var loser_panel = _panel_for_player(loser)

	_refresh_ui()
	if success:
		_set_sticky_hint("UI_FRACTALITY_PAYOFF", {
			"name": _character_display_name(winner_character),
		})
		winner_panel.set_finisher_state("winner", finisher_kind)
		loser_panel.set_finisher_state("loser", finisher_kind)
		hud.show_hint("UI_FRACTALITY_PAYOFF", {
			"name": _character_display_name(winner_character),
		})
	else:
		_set_sticky_hint("UI_FRACTALITY_PLAIN_WIN", {
			"name": _character_display_name(winner_character),
		})
		winner_panel.set_finisher_state("winner", "plain")
		loser_panel.set_finisher_state("loser", "plain")
		hud.show_hint("UI_FRACTALITY_PLAIN_WIN", {
			"name": _character_display_name(winner_character),
		})
	_show_result_overlay()
	_fractality_winner = BoardLogic.EMPTY


func _get_fractality_target_boards() -> Array:
	if not is_fractality_active():
		return []
	if _fractality_step < 0 or _fractality_step >= _fractality_sequence.size():
		return []
	return [_fractality_sequence[_fractality_step]]


func _generate_fractality_targets() -> Array[Vector2i]:
	var available: Array[int] = []
	for flat_idx: int in 81:
		available.append(flat_idx)
	available.shuffle()

	var targets: Array[Vector2i] = []
	for i: int in min(FRACTALITY_TARGET_COUNT, available.size()):
		var flat_idx: int = available[i]
		targets.append(Vector2i(int(flat_idx / 9), flat_idx % 9))
	return targets


func _get_fractality_control_mode(winner: int) -> String:
	if game_state.mode == GameStateScript.Mode.PVE and winner == BoardLogic.PLAYER2:
		return FRACTALITY_CONTROL_AI_AUTO
	return FRACTALITY_CONTROL_HUMAN


func _run_ai_fractality(run_id: int, match_run_id: int) -> void:
	if match_run_id != _match_run_id or not _is_fractality_run_active(run_id):
		return

	var should_succeed := _should_ai_fractality_succeed()
	if not should_succeed:
		var visible_steps: int = min(4, max(1, _fractality_targets.size() - 1))
		for i: int in visible_steps:
			await get_tree().create_timer(ai_fractality_click_delay).timeout
			if match_run_id != _match_run_id or not _is_fractality_run_active(run_id):
				return
			_accept_fractality_target(_fractality_targets[i])
		await get_tree().create_timer(ai_fractality_click_delay).timeout
		if match_run_id == _match_run_id and _is_fractality_run_active(run_id):
			_finish_fractality(false, "UI_FRACTALITY_WRONG")
		return

	for point: Vector2i in _fractality_targets.duplicate():
		await get_tree().create_timer(ai_fractality_click_delay).timeout
		if match_run_id != _match_run_id or not _is_fractality_run_active(run_id):
			return
		_accept_fractality_target(point)


func _is_fractality_run_active(run_id: int) -> bool:
	return is_inside_tree() and is_fractality_active() and _fractality_run_id == run_id


func _should_ai_fractality_succeed() -> bool:
	if _ai_fractality_forced_result >= 0:
		return _ai_fractality_forced_result == 1
	return randf() <= _ai_fractality_success_probability()


func _ai_fractality_success_probability() -> float:
	match ai_difficulty:
		AIPlayerScript.Difficulty.EASY:
			return 0.4
		AIPlayerScript.Difficulty.HARD:
			return 0.8
		AIPlayerScript.Difficulty.EXTRA_HARD:
			return 0.95
		_:
			return 0.6


func _show_fractality_hint() -> void:
	var key := "UI_FRACTALITY_AI_TIMER" if _fractality_control_mode == FRACTALITY_CONTROL_AI_AUTO else "UI_FRACTALITY_FINISH_TIMER"
	hud.show_hint(key, {
		"time": "%.1f" % _fractality_remaining,
	})


func _stop_fractality_timer() -> void:
	if _fractality_timer != null:
		if is_instance_valid(_fractality_timer):
			_fractality_timer.stop()
			_fractality_timer.queue_free()
		_fractality_timer = null


func get_fractality_targets_for_test() -> Array[Vector2i]:
	return _fractality_targets.duplicate()


func get_fractality_clicked_for_test() -> Array[Vector2i]:
	return _fractality_clicked.duplicate()


func _get_fractality_sequence_for_player(player: int) -> Array[int]:
	var character = game_state.get_character_for_player(player)
	var sequence: Array[int] = []
	if character == null:
		return sequence

	for point: Vector2i in character.fractality_pattern:
		var board_idx := point.y * 3 + point.x
		if board_idx >= 0 and board_idx < 9:
			sequence.append(board_idx)
	return sequence


func _fractality_feedback_kind() -> String:
	var character = game_state.get_character_for_player(_fractality_winner)
	if character != null and character.ability_id == "freeze_board":
		return "freeze"
	return "spear"


func _fractality_kind_for_player(player: int) -> String:
	var character = game_state.get_character_for_player(player)
	if character != null and character.ability_id == "freeze_board":
		return "freeze"
	return "spear"


func _character_display_name(character) -> String:
	return "?" if character == null else character.display_name


func _format_translation(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text


func _panel_for_player(player: int):
	return player1_panel if player == BoardLogic.PLAYER1 else player2_panel


func _side_for_player(player: int) -> String:
	return "left" if player == BoardLogic.PLAYER1 else "right"


func _hide_payoff_layers() -> void:
	_finisher_match_run_id = -1
	if finisher_scene != null:
		finisher_scene.hide_finisher()
	if draw_scene != null:
		draw_scene.hide_draw()
	_hide_result_overlay()


func _create_center_banner() -> void:
	_center_banner = PanelContainer.new()
	_center_banner.name = "CenterBanner"
	_center_banner.visible = false
	_center_banner.z_index = 80
	_center_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center_banner)

	var overlay_style := StyleBoxFlat.new()
	overlay_style.bg_color = Color(0, 0, 0, 0)
	overlay_style.set_border_width_all(0)
	_center_banner.add_theme_stylebox_override("panel", overlay_style)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center_banner.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(330, 42)
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#061827f2")
	panel_style.border_color = Color("#70e7ff")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	_center_banner_label = Label.new()
	_center_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_center_banner_label.add_theme_font_size_override("font_size", 13)
	_center_banner_label.add_theme_color_override("font_color", Color("#e8fbff"))
	margin.add_child(_center_banner_label)

	_center_banner_timer = Timer.new()
	_center_banner_timer.one_shot = true
	_center_banner_timer.timeout.connect(_hide_center_banner)
	add_child(_center_banner_timer)


func _show_center_banner(key: String, values: Dictionary = {}, seconds: float = 3.0) -> void:
	if _center_banner == null:
		return
	_center_banner_key = key
	_center_banner_values = values.duplicate()
	_refresh_center_banner_text()
	_center_banner.visible = true
	if _center_banner_timer != null:
		_center_banner_timer.stop()
		_center_banner_timer.wait_time = seconds
		_center_banner_timer.start()


func _hide_center_banner() -> void:
	if _center_banner_timer != null:
		_center_banner_timer.stop()
	if _center_banner != null:
		_center_banner.visible = false
	_center_banner_key = ""
	_center_banner_values = {}


func _refresh_center_banner_text() -> void:
	if _center_banner_label == null or _center_banner_key.is_empty():
		return
	_center_banner_label.text = _format_translation(_center_banner_key, _center_banner_values)


func get_center_banner_text_for_test() -> String:
	if _center_banner == null or not _center_banner.visible:
		return ""
	return _center_banner_label.text


func is_center_banner_visible_for_test() -> bool:
	return _center_banner != null and _center_banner.visible


func _create_result_overlay() -> void:
	result_overlay = PanelContainer.new()
	result_overlay.name = "ResultOverlay"
	result_overlay.visible = false
	result_overlay.z_index = 100
	result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(result_overlay)

	var overlay_style := StyleBoxFlat.new()
	overlay_style.bg_color = Color(0.02, 0.025, 0.035, 0.62)
	overlay_style.border_color = Color("#f6c453")
	overlay_style.set_border_width_all(0)
	overlay_style.set_corner_radius_all(0)
	result_overlay.add_theme_stylebox_override("panel", overlay_style)

	var center := CenterContainer.new()
	result_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(260, 122)
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#10131b")
	panel_style.border_color = Color("#f6c453")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 8)
	margin.add_child(stack)

	_result_title_label = Label.new()
	_result_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title_label.add_theme_font_size_override("font_size", 18)
	_result_title_label.add_theme_color_override("font_color", Color("#f7f1de"))
	stack.add_child(_result_title_label)

	_result_body_label = Label.new()
	_result_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body_label.add_theme_font_size_override("font_size", 11)
	_result_body_label.add_theme_color_override("font_color", Color("#b9c0d0"))
	stack.add_child(_result_body_label)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 8)
	stack.add_child(actions)

	_result_restart_button = Button.new()
	_result_restart_button.focus_mode = Control.FOCUS_NONE
	_result_restart_button.custom_minimum_size = Vector2(86, 28)
	_result_restart_button.pressed.connect(restart_game)
	actions.add_child(_result_restart_button)

	_result_menu_button = Button.new()
	_result_menu_button.focus_mode = Control.FOCUS_NONE
	_result_menu_button.custom_minimum_size = Vector2(72, 28)
	_result_menu_button.pressed.connect(_on_menu_requested)
	actions.add_child(_result_menu_button)


func _show_result_overlay() -> void:
	if result_overlay == null:
		return
	result_overlay.visible = true
	_refresh_result_overlay_texts()


func _hide_result_overlay() -> void:
	if result_overlay != null:
		result_overlay.visible = false


func _refresh_result_overlay_texts() -> void:
	if result_overlay == null or _result_title_label == null:
		return
	if game_state == null:
		return
	_result_restart_button.text = tr("UI_RESTART")
	_result_menu_button.text = tr("UI_MENU")
	_result_body_label.text = tr("UI_RESULT_NEXT_ACTION")
	if game_state.game_won_by != BoardLogic.EMPTY:
		var character = game_state.get_character_for_player(game_state.game_won_by)
		var key := "UI_FRACTALITY_PAYOFF" if _result_fractality_success else "UI_FRACTALITY_PLAIN_WIN"
		_result_title_label.text = _format_translation(key, {
			"name": _character_display_name(character),
		})
	else:
		_result_title_label.text = tr("UI_DRAW_SCENE_TITLE")


func is_result_overlay_visible_for_test() -> bool:
	return result_overlay != null and result_overlay.visible


func get_result_title_for_test() -> String:
	return "" if _result_title_label == null else _result_title_label.text


func _audio_manager():
	return get_node_or_null("/root/AudioManager")


func _play_ui_audio(key: String) -> void:
	var audio = _audio_manager()
	if audio != null and audio.has_method("play_ui"):
		audio.play_ui(key)


func _play_character_audio(character, key: String) -> void:
	var audio = _audio_manager()
	if audio != null and audio.has_method("play_character"):
		audio.play_character(character, key)


func _play_finisher_audio(character, key: String) -> void:
	var audio = _audio_manager()
	if audio != null and audio.has_method("play_finisher"):
		audio.play_finisher(character, key)


func _play_draw_audio(key: String) -> void:
	var audio = _audio_manager()
	if audio != null and audio.has_method("play_draw"):
		audio.play_draw(key)


func _queue_ai_turn_if_needed() -> void:
	if game_state.mode != GameStateScript.Mode.PVE:
		return
	if not game_state.game_active:
		return
	if game_state.current_player != BoardLogic.PLAYER2:
		return
	if ai_thinking:
		return

	ai_thinking = true
	_refresh_ui()
	player2_panel.play_turn_pulse()
	call_deferred("_make_ai_move", _match_run_id)


func _make_ai_move(run_id: int) -> void:
	if run_id != _match_run_id:
		return
	if game_state == null or not game_state.game_active:
		ai_thinking = false
		_refresh_ui()
		return

	if game_state.mode != GameStateScript.Mode.PVE or game_state.current_player != BoardLogic.PLAYER2:
		ai_thinking = false
		_refresh_ui()
		return

	await get_tree().create_timer(0.35).timeout
	if run_id != _match_run_id:
		return
	if game_state == null or not game_state.game_active:
		ai_thinking = false
		_refresh_ui()
		return
	if game_state.mode != GameStateScript.Mode.PVE or game_state.current_player != BoardLogic.PLAYER2:
		ai_thinking = false
		_refresh_ui()
		return

	var move: Vector2i = _ai_player.get_move(game_state.board, ai_difficulty)
	move = _valid_ai_move_or_fallback(move)
	if move == AIPlayerScript.INVALID_MOVE:
		ai_thinking = false
		_refresh_ui()
		return

	_use_ai_ability_if_ready(move)
	game_state.make_move(move.x, move.y)
	ai_thinking = false
	_refresh_ui()


func _is_waiting_for_ai() -> bool:
	if game_state == null:
		return false
	return ai_thinking or (
		game_state.mode == GameStateScript.Mode.PVE
		and game_state.game_active
		and game_state.current_player == BoardLogic.PLAYER2
	)


func _use_ai_ability_if_ready(planned_move: Vector2i) -> void:
	if not game_state.can_current_player_use_ability():
		return

	var target_board_idx := _choose_ai_freeze_target(planned_move)
	if target_board_idx == -1:
		return

	game_state.use_ability(target_board_idx)


func _choose_ai_freeze_target(planned_move: Vector2i) -> int:
	if _can_ai_freeze_target(planned_move.y, planned_move.x) and _board_has_immediate_threat(planned_move.y, BoardLogic.PLAYER1):
		return planned_move.y

	if game_state.board.active_board == BoardLogic.FREE_CHOICE:
		return _first_player_threat_board(planned_move.x)

	return -1


func _first_player_threat_board(excluded_board_idx: int = -1) -> int:
	for board_idx: int in 9:
		if _can_ai_freeze_target(board_idx, excluded_board_idx) and _board_has_immediate_threat(board_idx, BoardLogic.PLAYER1):
			return board_idx
	return -1


func _can_ai_freeze_target(target_board_idx: int, planned_move_board_idx: int) -> bool:
	if target_board_idx == planned_move_board_idx:
		return false
	if not _is_open_board(target_board_idx):
		return false
	return not game_state.is_board_frozen(target_board_idx)


func _valid_ai_move_or_fallback(move: Vector2i) -> Vector2i:
	if move != AIPlayerScript.INVALID_MOVE and game_state.ability_system.can_player_move_to_board(BoardLogic.PLAYER2, move.x):
		return move
	for candidate: Vector2i in game_state.board.get_valid_moves():
		if game_state.ability_system.can_player_move_to_board(BoardLogic.PLAYER2, candidate.x):
			return candidate
	return AIPlayerScript.INVALID_MOVE


func _board_has_immediate_threat(board_idx: int, player: int) -> bool:
	if not _is_open_board(board_idx):
		return false
	var cells: Array = game_state.board.small_boards[board_idx]
	for line: Array in BoardLogic.WIN_LINES:
		var player_count := 0
		var empty_count := 0
		for cell_idx: int in line:
			if cells[cell_idx] == player:
				player_count += 1
			elif cells[cell_idx] == BoardLogic.EMPTY:
				empty_count += 1
		if player_count == 2 and empty_count == 1:
			return true
	return false


func _is_open_board(board_idx: int) -> bool:
	if board_idx < 0 or board_idx > 8:
		return false
	if game_state.board.board_winners[board_idx] != BoardLogic.EMPTY:
		return false
	return not game_state.board.is_board_full(board_idx)


func _first_open_board() -> int:
	for board_idx: int in 9:
		if _is_open_board(board_idx):
			return board_idx
	return -1


func _first_open_board_except(excluded_board_idx: int) -> int:
	for board_idx: int in 9:
		if board_idx != excluded_board_idx and _is_open_board(board_idx):
			return board_idx
	return -1


func _set_sticky_hint(key: String, values: Dictionary = {}) -> void:
	_sticky_hint_key = key
	_sticky_hint_values = values.duplicate()


func _clear_sticky_hint() -> void:
	_sticky_hint_key = ""
	_sticky_hint_values = {}


func _on_move_made(board_idx: int, cell_idx: int, _player: int) -> void:
	ability_targeting = false
	if _ui_state == UI_STATE_ABILITY_TARGETING:
		_ui_state = UI_STATE_NORMAL
	_refresh_ui()
	_play_character_audio(game_state.get_character_for_player(_player), "mark_place")
	meta_board.get_board(board_idx).get_cell(cell_idx).play_mark_feedback()
	if game_state.game_active and game_state.active_board != BoardLogic.FREE_CHOICE:
		meta_board.get_board(game_state.active_board).play_access_feedback("active")


func _on_board_won(_board_idx: int, _player: int) -> void:
	_refresh_ui()
	meta_board.get_board(_board_idx).play_winner_mark_feedback()


func _on_game_won(player: int) -> void:
	ability_targeting = false
	_clear_sticky_hint()
	game_state.game_active = false
	game_state.game_won_by = player
	_start_fractality(player)


func _on_game_draw() -> void:
	ability_targeting = false
	_clear_sticky_hint()
	_ui_state = UI_STATE_MATCH_ENDED
	game_state.game_active = false
	_refresh_ui()
	draw_scene.show_draw(
		game_state.get_character_for_player(BoardLogic.PLAYER1),
		game_state.get_character_for_player(BoardLogic.PLAYER2))
	_play_draw_audio("disco_jingle")
	_play_draw_audio("milk_sip_loop")
	hud.show_draw()
	_show_result_overlay()


func _on_active_board_changed(_board_idx: int) -> void:
	_refresh_ui()
	if game_state.game_active and game_state.active_board != BoardLogic.FREE_CHOICE:
		meta_board.get_board(game_state.active_board).play_access_feedback("active")


func _on_turn_changed(_player: int) -> void:
	_refresh_ui()
	get_active_player_panel_for_test().play_turn_pulse()


func _on_ability_used(_player: int, ability_id: String, target_board_idx: int) -> void:
	if ability_targeting:
		_ui_state = UI_STATE_NORMAL
	var feedback_kind := "freeze" if ability_id == "freeze_board" else "spear"
	if ability_id == "freeze_board":
		_last_freeze_user_player = _player
		_last_freeze_board_idx = target_board_idx
		var character = game_state.get_character_for_player(_player)
		var values := {
			"name": _character_display_name(character),
			"board": str(target_board_idx + 1),
		}
		_set_sticky_hint("UI_ABILITY_FREEZE_EVENT", values)
		_refresh_ui()
		meta_board.get_board(target_board_idx).play_access_feedback(feedback_kind)
		hud.show_hint("UI_ABILITY_FREEZE_EVENT", values)
		_show_center_banner("UI_ABILITY_FREEZE_EVENT", values, 3.0)
	else:
		hud.show_ability_result(ability_id, target_board_idx)
		meta_board.get_board(target_board_idx).play_access_feedback(feedback_kind)


func _on_ability_state_changed() -> void:
	_refresh_ui()


func _on_language_selected(_locale: String) -> void:
	_refresh_ui()


func _on_locale_changed(locale: String) -> void:
	hud.refresh_language_options(locale)
	if finisher_scene != null:
		finisher_scene.refresh_texts()
	if draw_scene != null:
		draw_scene.refresh_texts()
	_refresh_center_banner_text()
	_refresh_ui()


func _on_menu_requested() -> void:
	_cancel_fractality()
	_hide_center_banner()
	_hide_payoff_layers()
	menu_requested.emit()


func _on_finisher_finished() -> void:
	if _finisher_match_run_id != _match_run_id:
		return
	if _ui_state != UI_STATE_FINISHER_PLAYING:
		return
	_ui_state = UI_STATE_MATCH_ENDED
	_apply_fractality_outcome(true)


func _on_active_board_released(reason: String, _board_idx: int, _player: int) -> void:
	if reason == "frozen_board":
		if _last_freeze_user_player != BoardLogic.EMPTY and _last_freeze_board_idx == _board_idx:
			var character = game_state.get_character_for_player(_last_freeze_user_player)
			_set_sticky_hint("UI_ABILITY_FREEZE_EVENT_ANY", {
				"name": _character_display_name(character),
				"board": str(_board_idx + 1),
			})
			hud.show_hint("UI_ABILITY_FREEZE_EVENT_ANY", {
				"name": _character_display_name(character),
				"board": str(_board_idx + 1),
			})
		else:
			_set_sticky_hint("UI_HINT_FROZEN_ANY")
			hud.show_hint("UI_HINT_FROZEN_ANY")
		if _board_idx >= 0 and _board_idx < 9:
			meta_board.get_board(_board_idx).play_access_feedback("freeze")


func _on_move_rejected(reason: String, _board_idx: int, _cell_idx: int) -> void:
	_play_ui_audio("invalid")
	match reason:
		"wrong_board":
			hud.show_hint("UI_HINT_WRONG_BOARD", {
				"board": str(game_state.active_board + 1),
			})
		"occupied_cell":
			hud.show_hint("UI_HINT_OCCUPIED")
		"frozen_board":
			hud.show_hint("UI_HINT_FROZEN")
			_show_center_banner("UI_HINT_FROZEN", {}, 1.5)
			if _board_idx >= 0 and _board_idx < 9:
				meta_board.get_board(_board_idx).play_access_feedback("freeze")
		"inactive_game":
			hud.show_hint("UI_HINT_INACTIVE")
		_:
			hud.show_hint("UI_HINT_INVALID")
