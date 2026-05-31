class_name GameScreen
extends Control

signal menu_requested()

const GameStateScript := preload("res://scripts/core/game_state.gd")
const AIPlayerScript := preload("res://scripts/core/ai_player.gd")
const FractalityFlowScript := preload("res://scripts/ui/fractality_flow.gd")
const AITurnControllerScript := preload("res://scripts/ui/ai_turn_controller.gd")
const FirstMatchOnboardingScript := preload("res://scripts/ui/first_match_onboarding.gd")
const GameScreenLayoutBuilderScript := preload("res://scripts/ui/game_screen_layout_builder.gd")
const MatchAudioBridgeScript := preload("res://scripts/ui/match_audio_bridge.gd")
const GameScreenPresenterScript := preload("res://scripts/ui/game_screen_presenter.gd")
const MatchEndControllerScript := preload("res://scripts/ui/match_end_controller.gd")
const GameScreenFeedbackScript := preload("res://scripts/ui/game_screen_feedback.gd")
const StatsRecorderScript := preload("res://scripts/ui/stats_recorder.gd")

const UI_STATE_NORMAL := "normal"
const UI_STATE_ABILITY_TARGETING := "ability_targeting"
const UI_STATE_WIN_BEAT := "win_beat"
const UI_STATE_FRACTALITY_FINISHER := "fractality_finisher"
const UI_STATE_FINISHER_PLAYING := "finisher_playing"
const UI_STATE_MATCH_ENDED := "match_ended"

var initial_mode: int = GameStateScript.Mode.PVP
var initial_ai_difficulty: int = AIPlayerScript.Difficulty.MEDIUM
var initial_player1_character = null
var initial_player2_character = null
var game_state: Node
var meta_board: GridContainer
var hud: PanelContainer
var player1_panel: PanelContainer
var player2_panel: PanelContainer
var finisher_scene: PanelContainer
var draw_scene: PanelContainer
var result_overlay
var center_banner
var transition_dip: ColorRect
var eye_blink
var fractality_flow
var ai_turn_controller
var onboarding
var ability_targeting: bool = false
var current_mode: int = GameStateScript.Mode.PVP
var ai_difficulty: int = AIPlayerScript.Difficulty.MEDIUM
var player1_character = null
var player2_character = null
var ai_fractality_click_delay: float = 0.3
## Пауза «момент победы» перед запуском Fractality-челленджа.
var win_beat_delay: float = 2.0
var finisher_result_delay: float = 0.8
var draw_result_delay: float = 3.0
var plain_win_delay: float = 2.0
var ai_thinking: bool = false
var _sticky_hint_key: String = ""
var _sticky_hint_values: Dictionary = {}
var _ui_state: String = UI_STATE_NORMAL
var _fractality_winner: int = BoardLogic.EMPTY
var _match_run_id: int = 0
var _finisher_match_run_id: int = -1
var _last_freeze_user_player: int = BoardLogic.EMPTY
var _last_freeze_board_idx: int = -1
## Spear-цепь: доска, перенаправленная redirect'ом, и кастер. Цепь висит до
## хода соперника (= конца действия суперсилы).
var _spear_chain_board: int = -1
var _spear_caster: int = BoardLogic.EMPTY
var _result_fractality_success: bool = false

var _ai_player = AIPlayerScript.new()
var _audio = MatchAudioBridgeScript.new()
var _stats_recorder: RefCounted


func _ready() -> void:
	current_mode = initial_mode
	ai_difficulty = initial_ai_difficulty
	player1_character = initial_player1_character
	player2_character = initial_player2_character
	_ensure_layout()
	_ensure_game_state()
	_connect_game_state_signals()
	start_new_game(current_mode)
	_audio.play_music(self, "battle_loop")


## Debug-хоткеи только для редактора/debug-сборки (в release Web-экспорт не активны):
## F9 — форсировать ничью, F10 — победа X (PLAYER1), F8 — победа O (PLAYER2).
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if game_state == null or not game_state.game_active:
		return
	match event.keycode:
		KEY_F9:
			_on_game_draw()
		KEY_F10:
			_on_game_won(BoardLogic.PLAYER1)
		KEY_F8:
			_on_game_won(BoardLogic.PLAYER2)


func start_new_game(game_mode: int = -1) -> void:
	_ensure_game_state()
	if game_mode == -1:
		game_mode = current_mode
	_match_run_id += 1
	current_mode = game_mode
	ability_targeting = false
	ai_thinking = false
	ai_turn_controller.cancel()
	_cancel_fractality()
	if _stats_recorder == null:
		_stats_recorder = StatsRecorderScript.new()
		_stats_recorder.profile_store = get_node_or_null("/root/ProfileStore")
	_finisher_match_run_id = -1
	_ui_state = UI_STATE_NORMAL
	_result_fractality_success = false
	_last_freeze_user_player = BoardLogic.EMPTY
	_last_freeze_board_idx = -1
	_spear_chain_board = -1
	_spear_caster = BoardLogic.EMPTY
	_audio.stop_draw_loop(self)
	_audio.duck_music(self, false)
	if eye_blink != null:
		eye_blink.stop_blinking()
	_clear_sticky_hint()
	_hide_center_banner()
	_hide_payoff_layers()
	game_state.start_game(current_mode, player1_character, player2_character)
	player1_character = game_state.player1_character
	player2_character = game_state.player2_character
	if meta_board != null:
		meta_board.clear_fractality_challenge()
	onboarding.start_match(game_state)
	_refresh_ui()
	_hide_payoff_layers()


func restart_game() -> void:
	_audio.play_ui(self, "click")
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
		_audio.play_ui(self, "click")
		var character = game_state.get_current_character()
		var ability_id: String = "" if character == null else character.ability_id
		var ability_accepted: bool = game_state.use_ability(board_idx, cell_idx)
		if ability_accepted:
			ability_targeting = false
			_ui_state = UI_STATE_NORMAL
			onboarding.on_ability_targeting_finished()
			_refresh_ui()
			hud.reset_status()
			hud.show_ability_result(ability_id, board_idx)
		else:
			hud.show_hint("UI_HINT_TARGET_BLOCKED")
		return ability_accepted

	# Звук хода — character mark_place (в _on_move_made), без общего click.
	var accepted: bool = game_state.make_move(board_idx, cell_idx)
	if accepted:
		_clear_sticky_hint()
		if meta_board != null:
			for board: PanelContainer in meta_board.boards:
				board.clear_access_feedback()
			if game_state.game_active and game_state.active_board != BoardLogic.FREE_CHOICE:
				meta_board.get_board(game_state.active_board).play_access_feedback("active")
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
	_audio.play_ui(self, "click")
	onboarding.on_ability_targeting_started(game_state)
	_refresh_ui()
	var character = game_state.get_current_character()
	if onboarding.active and not onboarding.hint_key.is_empty():
		hud.show_hint(onboarding.hint_key, onboarding.hint_values)
	elif character != null and character.ability_id == "redirect_target_board":
		hud.show_hint("UI_HINT_SPEAR_TARGET")
	elif character != null and character.ability_id == "clear_horizontal_line":
		hud.show_hint("UI_HINT_LIGHTNING_TARGET")
	elif character != null and character.ability_id == "erase_symbol":
		hud.show_hint("UI_HINT_SOUL_TARGET")
	else:
		hud.show_hint("UI_HINT_FREEZE_TARGET")
	return true


func is_ability_targeting() -> bool:
	return ability_targeting

func is_fractality_active() -> bool:
	return fractality_flow != null and fractality_flow.is_active()

func is_finisher_playing() -> bool:
	return _ui_state == UI_STATE_FINISHER_PLAYING

func set_ai_fractality_forced_result_for_test(success: bool) -> void:
	if fractality_flow != null:
		fractality_flow.set_ai_forced_result_for_test(success)

func is_ai_fractality_active_for_test() -> bool:
	return fractality_flow != null and fractality_flow.is_ai_auto()

func handle_fractality_cell_selected(board_idx: int, _cell_idx: int) -> bool:
	if not is_fractality_active():
		return false
	if not fractality_flow.is_ai_auto():
		_audio.play_ui(self, "click")
	return fractality_flow.handle_cell_selected(board_idx, _cell_idx)


func refresh_for_test() -> void:
	_refresh_ui()

func force_ai_turn_for_test() -> void:
	ai_thinking = true
	_refresh_ui()
	hud.show_hint("UI_HINT_AI_THINKING")


func reset_onboarding_for_test() -> void:
	if onboarding != null:
		onboarding.reset_session_for_test()

func _ensure_layout() -> void:
	if meta_board != null:
		return

	var nodes := GameScreenLayoutBuilderScript.build(self)
	meta_board = nodes["meta_board"]
	hud = nodes["hud"]
	player1_panel = nodes["player1_panel"]
	player2_panel = nodes["player2_panel"]
	finisher_scene = nodes["finisher_scene"]
	draw_scene = nodes["draw_scene"]
	center_banner = nodes["center_banner"]
	result_overlay = nodes["result_overlay"]
	result_overlay.profile_store = get_node_or_null("/root/ProfileStore")
	transition_dip = nodes["transition_dip"]
	eye_blink = nodes["eye_blink"]

	fractality_flow = FractalityFlowScript.new()
	fractality_flow.ai_click_delay = ai_fractality_click_delay
	fractality_flow.started.connect(_on_fractality_started)
	fractality_flow.target_marked.connect(_on_fractality_target_marked)
	fractality_flow.target_missed.connect(_on_fractality_target_missed)
	fractality_flow.fill_advanced.connect(_on_fractality_fill_advanced)
	fractality_flow.finished.connect(_on_fractality_finished)
	add_child(fractality_flow)

	ai_turn_controller = AITurnControllerScript.new()
	ai_turn_controller.set_ai_player_for_test(_ai_player)
	ai_turn_controller.thinking_started.connect(_on_ai_thinking_started)
	ai_turn_controller.thinking_finished.connect(_on_ai_thinking_finished)
	add_child(ai_turn_controller)

	onboarding = FirstMatchOnboardingScript.new()
	onboarding.changed.connect(_refresh_ui)
	add_child(onboarding)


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
	if not game_state.ability_resolved.is_connected(_on_ability_resolved):
		game_state.ability_resolved.connect(_on_ability_resolved)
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
	GameScreenPresenterScript.refresh(self)


func get_active_player_panel_for_test() -> PanelContainer:
	return player1_panel if game_state.current_player == BoardLogic.PLAYER1 else player2_panel


func finish_fractality_timeout_for_test() -> void:
	fractality_flow.finish_timeout_for_test()


func finish_finisher_for_test() -> void:
	call_deferred("_finish_finisher_for_test_deferred")


func _finish_finisher_for_test_deferred() -> void:
	if finisher_scene != null:
		finisher_scene.finish_now_for_test()


func _start_fractality(winner: int) -> void:
	_fractality_winner = winner
	_hide_result_overlay()
	_play_dip()
	var control_mode := FractalityFlowScript.CONTROL_AI_AUTO \
		if game_state.mode == GameStateScript.Mode.PVE and winner == BoardLogic.PLAYER2 \
		else FractalityFlowScript.CONTROL_HUMAN
	fractality_flow.ai_click_delay = ai_fractality_click_delay
	fractality_flow.start(winner, control_mode, ai_difficulty)


func _on_fractality_started() -> void:
	_ui_state = UI_STATE_FRACTALITY_FINISHER
	_hide_center_banner()
	_refresh_ui()
	GameScreenPresenterScript.show_fractality_hint(self)
	_audio.play_ui(self, "fractality_prompt")


func _on_fractality_target_marked(point: Vector2i) -> void:
	meta_board.get_board(point.x).get_cell(point.y).set_fractality_state(true, true,
		_fractality_winner, game_state.get_character_for_player(_fractality_winner))
	meta_board.get_board(point.x).get_cell(point.y).play_mark_feedback()


## Промах: тряска мета-доски + звук, без мгновенного провала челленджа.
func _on_fractality_target_missed(_point: Vector2i) -> void:
	_audio.play_ui(self, "invalid")
	_play_fractality_miss_feedback()
	if is_fractality_active():
		GameScreenPresenterScript.show_fractality_hint(self)


func _play_fractality_miss_feedback() -> void:
	if meta_board == null or not is_inside_tree():
		return
	meta_board.pivot_offset = meta_board.size * 0.5
	var tween := create_tween()
	tween.tween_property(meta_board, "rotation", deg_to_rad(2.6), 0.05)
	tween.tween_property(meta_board, "rotation", deg_to_rad(-2.6), 0.07)
	tween.tween_property(meta_board, "rotation", 0.0, 0.06)


func _on_fractality_fill_advanced(filled: int) -> void:
	if not is_fractality_active():
		return
	# Звуковой тик на последних шагах заполнения таймера.
	if filled >= FractalityFlowScript.TIMER_STEPS - FractalityFlowScript.LAST_STEPS_WARN \
			and filled < FractalityFlowScript.TIMER_STEPS:
		_audio.play_ui(self, "timer_last_second")
	meta_board.refresh_fractality_challenge(
		fractality_flow.revealed_targets(), fractality_flow.clicked,
		_fractality_winner, game_state.get_character_for_player(_fractality_winner),
		fractality_flow.filled_timer_cells())
	GameScreenPresenterScript.show_fractality_hint(self)


func _on_fractality_finished(success: bool, _reason_key: String) -> void:
	_result_fractality_success = success
	if success and _stats_recorder != null:
		_stats_recorder.record_fractality_success(current_mode)
	if success:
		_audio.play_ui(self, "fractality_success")
		MatchEndControllerScript.start_finisher_payoff(self)
	else:
		_audio.play_ui(self, "fractality_fail")
		_ui_state = UI_STATE_MATCH_ENDED
		MatchEndControllerScript.apply_fractality_outcome(self, false)


func _cancel_fractality() -> void:
	if fractality_flow != null:
		fractality_flow.cancel()
	_fractality_winner = BoardLogic.EMPTY
	_finisher_match_run_id = -1
	if meta_board != null:
		meta_board.clear_fractality_challenge()
	if finisher_scene != null:
		finisher_scene.hide_finisher()


func get_fractality_targets_for_test() -> Array[Vector2i]:
	return fractality_flow.get_targets_for_test()


func get_fractality_clicked_for_test() -> Array[Vector2i]:
	return fractality_flow.get_clicked_for_test()


func _character_display_name(character) -> String:
	return GameScreenPresenterScript.character_display_name(character)


func _hide_payoff_layers() -> void:
	MatchEndControllerScript.hide_payoff_layers(self)


func _show_center_banner(key: String, values: Dictionary = {}, seconds: float = 3.0) -> void:
	center_banner.show_banner(key, values, seconds)


func _hide_center_banner() -> void:
	if center_banner != null:
		center_banner.hide_banner()


func _refresh_center_banner_text() -> void:
	if center_banner != null:
		center_banner.refresh_text()


func get_center_banner_text_for_test() -> String:
	return "" if center_banner == null else center_banner.get_text_for_test()


func is_center_banner_visible_for_test() -> bool:
	return center_banner != null and center_banner.is_showing()


func _show_result_overlay() -> void:
	if result_overlay != null:
		result_overlay.show_pve_stats = (current_mode == GameStateScript.Mode.PVE)
	result_overlay.show_result(game_state, _result_fractality_success)


func _schedule_fractality_result_overlay() -> void:
	var run_id := _match_run_id
	call_deferred("_show_fractality_result_after_delay", run_id)


func _show_fractality_result_after_delay(run_id: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(maxf(finisher_result_delay, 0.0)).timeout
	if _match_run_id != run_id or _ui_state != UI_STATE_FINISHER_PLAYING:
		return
	_ui_state = UI_STATE_MATCH_ENDED
	MatchEndControllerScript.apply_fractality_outcome(self, true)


## Провал/таймаут Fractality: дать «plain win»-биту проиграться, прежде чем
## показать result overlay.
func _schedule_plain_win_result_overlay() -> void:
	var run_id := _match_run_id
	call_deferred("_show_plain_win_result_after_delay", run_id)


func _show_plain_win_result_after_delay(run_id: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(maxf(plain_win_delay, 0.0)).timeout
	if _match_run_id != run_id or _ui_state != UI_STATE_MATCH_ENDED:
		return
	_play_dip()
	_show_result_overlay()


func _schedule_draw_result_overlay() -> void:
	var run_id := _match_run_id
	call_deferred("_show_draw_result_after_delay", run_id)


func _show_draw_result_after_delay(run_id: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(maxf(draw_result_delay, 0.0)).timeout
	if _match_run_id != run_id or _ui_state != UI_STATE_MATCH_ENDED:
		return
	if draw_scene == null or not draw_scene.is_showing():
		return
	draw_scene.hide_draw()
	# Молочный loop продолжает играть под result overlay, пока висит меню;
	# останавливается только на restart / menu.
	_show_result_overlay()


func _hide_result_overlay() -> void:
	if result_overlay != null:
		result_overlay.hide_result()


func is_result_overlay_visible_for_test() -> bool:
	return result_overlay != null and result_overlay.is_showing()


func _tournament_attach_listeners(menu) -> void:
	if game_state == null:
		return
	if not game_state.game_won.is_connected(menu._on_tournament_game_won):
		game_state.game_won.connect(menu._on_tournament_game_won)
	if not game_state.game_draw.is_connected(menu._on_tournament_game_draw):
		game_state.game_draw.connect(menu._on_tournament_game_draw)


func get_result_title_for_test() -> String:
	return "" if result_overlay == null else result_overlay.get_title_for_test()


func _queue_ai_turn_if_needed() -> void:
	ai_turn_controller.set_ai_player_for_test(_ai_player)
	ai_turn_controller.queue_turn(game_state, ai_difficulty)


func _is_waiting_for_ai() -> bool:
	if game_state == null:
		return false
	return ai_thinking or ai_turn_controller.thinking


func _on_ai_thinking_started() -> void:
	ai_thinking = true
	_refresh_ui()
	player2_panel.play_turn_pulse()


func _on_ai_thinking_finished() -> void:
	ai_thinking = false
	_refresh_ui()


func _set_sticky_hint(key: String, values: Dictionary = {}) -> void:
	_sticky_hint_key = key
	_sticky_hint_values = values.duplicate()


func _clear_sticky_hint() -> void:
	_sticky_hint_key = ""
	_sticky_hint_values = {}


func _on_move_made(board_idx: int, cell_idx: int, _player: int) -> void:
	ability_targeting = false
	onboarding.on_ability_targeting_finished()
	if _ui_state == UI_STATE_ABILITY_TARGETING:
		_ui_state = UI_STATE_NORMAL
	# Spear-цепь завершается, когда соперник (не кастер) делает ход.
	if _spear_chain_board != -1 and _player != _spear_caster:
		_spear_chain_board = -1
		_spear_caster = BoardLogic.EMPTY
	onboarding.on_move_made(game_state)
	_refresh_ui()
	_audio.play_character(self, game_state.get_character_for_player(_player), "mark_place")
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
	_fractality_winner = player
	_ui_state = UI_STATE_WIN_BEAT
	if _stats_recorder != null:
		_stats_recorder.record_match_won(
			current_mode, player,
			game_state.get_character_for_player(BoardLogic.PLAYER1),
			game_state.get_character_for_player(BoardLogic.PLAYER2))
	_refresh_ui()
	_play_win_beat(player)
	if win_beat_delay <= 0.0:
		_start_fractality(player)
	else:
		call_deferred("_start_fractality_after_win_beat", _match_run_id, player)


## «Момент победы»: до Fractality игрок успевает осознать выигрыш.
func _play_win_beat(player: int) -> void:
	var winner_character = game_state.get_character_for_player(player)
	_show_center_banner("UI_WIN_BEAT", {
		"name": _character_display_name(winner_character),
	}, maxf(win_beat_delay, 0.1))
	_audio.play_ui(self, "match_win")
	_audio.play_announcer(self, "finish_him")
	_audio.duck_music(self, true)


func _start_fractality_after_win_beat(run_id: int, player: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(maxf(win_beat_delay, 0.0)).timeout
	if _match_run_id != run_id or _ui_state != UI_STATE_WIN_BEAT:
		return
	_start_fractality(player)


## Короткое затемнение-«дип», смягчающее склейку между фазами матча.
func _play_dip() -> void:
	if transition_dip == null or not is_inside_tree():
		return
	transition_dip.visible = true
	transition_dip.color = Color(0.0, 0.0, 0.0, 0.0)
	var tween := create_tween()
	tween.tween_property(transition_dip, "color:a", 0.82, 0.16)
	tween.tween_property(transition_dip, "color:a", 0.0, 0.26)
	tween.tween_callback(func() -> void:
		if transition_dip != null:
			transition_dip.visible = false
	)


func _on_game_draw() -> void:
	if _stats_recorder != null:
		_stats_recorder.record_match_draw(
			current_mode,
			game_state.get_character_for_player(BoardLogic.PLAYER1),
			game_state.get_character_for_player(BoardLogic.PLAYER2))
	MatchEndControllerScript.handle_draw(self)


func _on_active_board_changed(_board_idx: int) -> void:
	_refresh_ui()
	if game_state.game_active and game_state.active_board != BoardLogic.FREE_CHOICE:
		meta_board.get_board(game_state.active_board).play_access_feedback("active")


func _on_turn_changed(_player: int) -> void:
	_refresh_ui()
	get_active_player_panel_for_test().play_turn_pulse()


func _on_ability_used(_player: int, ability_id: String, target_board_idx: int) -> void:
	GameScreenFeedbackScript.on_ability_used(self, _player, ability_id, target_board_idx)
	# Spear ставит held-цепь на выбранную доску до хода соперника туда.
	if ability_id == "redirect_target_board":
		_spear_chain_board = target_board_idx
		_spear_caster = _player


func _on_ability_resolved(_player: int, ability_id: String, target_board_idx: int,
		target_cell_idx: int, affected_cells: Array) -> void:
	GameScreenFeedbackScript.on_ability_resolved(self, _player, ability_id, target_board_idx,
		target_cell_idx, affected_cells)


func _on_ability_state_changed() -> void:
	_refresh_ui()


func _on_language_selected(_locale: String) -> void:
	_audio.play_ui(self, "click")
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
	_audio.play_ui(self, "click")
	_audio.stop_draw_loop(self)
	if eye_blink != null:
		eye_blink.stop_blinking()
	_cancel_fractality()
	_hide_center_banner()
	_hide_payoff_layers()
	menu_requested.emit()


func _on_finisher_finished() -> void:
	MatchEndControllerScript.handle_finisher_finished(self)


func _on_active_board_released(reason: String, _board_idx: int, _player: int) -> void:
	GameScreenFeedbackScript.on_active_board_released(self, reason, _board_idx, _player)


func _on_move_rejected(reason: String, _board_idx: int, _cell_idx: int) -> void:
	GameScreenFeedbackScript.on_move_rejected(self, reason, _board_idx, _cell_idx)
