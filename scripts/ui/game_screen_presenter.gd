class_name GameScreenPresenter
extends RefCounted

## Собирает визуальное состояние GameScreen, чтобы экран не держал всю UI-логику.


static func refresh(screen) -> void:
	if screen.is_fractality_active():
		screen.meta_board.refresh_fractality_challenge(screen.fractality_flow.revealed_targets(),
			screen.fractality_flow.clicked, screen._fractality_winner,
			screen.game_state.get_character_for_player(screen._fractality_winner))
	else:
		screen.meta_board.refresh_from_game_state(screen.game_state, screen.ability_targeting, [],
			screen.onboarding.highlight_boards, screen.onboarding.ghost_targeting)

	refresh_player_panels(screen)
	if screen.result_overlay != null:
		screen.result_overlay.refresh_texts()

	screen.hud.update_turn(screen.game_state.current_player)
	screen.hud.update_character(screen.game_state.get_current_character())
	screen.hud.update_active_board(screen.game_state.active_board)
	screen.hud.update_ability(screen.game_state.get_current_character(),
		screen.game_state.can_current_player_use_ability() and not screen._is_waiting_for_ai(),
		screen.ability_targeting)

	if screen.is_fractality_active():
		show_fractality_hint(screen)
	elif screen.is_finisher_playing():
		screen.hud.show_hint("UI_FINISHER_PLAYING", {
			"name": character_display_name(screen.game_state.get_character_for_player(screen._fractality_winner)),
		})
	elif screen.game_state.game_active:
		_refresh_active_match_hint(screen)
	elif screen._sticky_hint_key == "UI_FRACTALITY_PAYOFF" or screen._sticky_hint_key == "UI_FRACTALITY_PLAIN_WIN":
		screen.hud.show_hint(screen._sticky_hint_key, screen._sticky_hint_values)
	elif screen.game_state.game_won_by != BoardLogic.EMPTY:
		screen.hud.show_winner(screen.game_state.game_won_by)
	elif screen.draw_scene != null and screen.draw_scene.is_showing():
		screen.hud.show_draw()


static func refresh_player_panels(screen) -> void:
	screen.player1_panel.set_character(screen.game_state.get_character_for_player(BoardLogic.PLAYER1), "X")
	screen.player2_panel.set_character(screen.game_state.get_character_for_player(BoardLogic.PLAYER2), "O")
	if screen._ui_state == "normal" or screen._ui_state == "ability_targeting":
		screen.player1_panel.clear_finisher_state()
		screen.player2_panel.clear_finisher_state()

	screen.player1_panel.set_ai_controlled(false)
	screen.player2_panel.set_ai_controlled(screen.game_state.mode == GameState.Mode.PVE)

	var active_player: int = screen.game_state.current_player
	var is_draw_result: bool = not screen.game_state.game_active \
		and screen.game_state.game_won_by == BoardLogic.EMPTY
	screen.player1_panel.set_active(screen.game_state.game_active and active_player == BoardLogic.PLAYER1)
	screen.player2_panel.set_active(screen.game_state.game_active and active_player == BoardLogic.PLAYER2)
	screen.player1_panel.set_result_state(screen.game_state.game_won_by == BoardLogic.PLAYER1,
		not screen.game_state.game_active)
	screen.player2_panel.set_result_state(screen.game_state.game_won_by == BoardLogic.PLAYER2,
		not screen.game_state.game_active)
	screen.player1_panel.set_draw_state(is_draw_result)
	screen.player2_panel.set_draw_state(is_draw_result)
	screen.player1_panel.set_ability_interactive(screen.game_state.game_active
		and active_player == BoardLogic.PLAYER1 and not screen._is_waiting_for_ai())
	screen.player2_panel.set_ability_interactive(screen.game_state.game_active
		and active_player == BoardLogic.PLAYER2
		and screen.game_state.mode != GameState.Mode.PVE
		and not screen._is_waiting_for_ai())

	screen.player1_panel.set_ability_state(screen.game_state.game_active
		and screen.game_state.ability_system.can_use_ability(BoardLogic.PLAYER1),
		screen.ability_targeting and active_player == BoardLogic.PLAYER1)
	screen.player2_panel.set_ability_state(screen.game_state.game_active
		and screen.game_state.ability_system.can_use_ability(BoardLogic.PLAYER2),
		screen.ability_targeting and active_player == BoardLogic.PLAYER2)


static func show_fractality_hint(screen) -> void:
	var flow = screen.fractality_flow
	var key: String
	if flow.is_ai_auto():
		key = "UI_FRACTALITY_AI_TIMER"
	elif flow.remaining <= 3.0:
		key = "UI_FRACTALITY_FINISH_TIMER_URGENT"
	else:
		key = "UI_FRACTALITY_FINISH_TIMER"
	screen.hud.show_hint(key, {
		"time": "%.1f" % flow.remaining,
	})


static func character_display_name(character) -> String:
	return "?" if character == null else character.display_name


static func _refresh_active_match_hint(screen) -> void:
	if screen._is_waiting_for_ai():
		screen.hud.show_hint("UI_HINT_AI_THINKING")
	elif screen.ability_targeting:
		if screen.onboarding.active and not screen.onboarding.hint_key.is_empty():
			screen.hud.show_hint(screen.onboarding.hint_key, screen.onboarding.hint_values)
		else:
			var character = screen.game_state.get_current_character()
			if character != null and character.ability_id == "redirect_target_board":
				screen.hud.show_hint("UI_HINT_SPEAR_TARGET")
			elif character != null and character.ability_id == "clear_horizontal_line":
				screen.hud.show_hint("UI_HINT_LIGHTNING_TARGET")
			elif character != null and character.ability_id == "erase_symbol":
				screen.hud.show_hint("UI_HINT_SOUL_TARGET")
			else:
				screen.hud.show_hint("UI_HINT_FREEZE_TARGET")
	elif screen.onboarding.active and not screen.onboarding.hint_key.is_empty():
		screen.hud.show_hint(screen.onboarding.hint_key, screen.onboarding.hint_values)
	elif not screen._sticky_hint_key.is_empty():
		screen.hud.show_hint(screen._sticky_hint_key, screen._sticky_hint_values)
	else:
		screen.hud.reset_status()
