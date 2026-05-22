class_name MatchEndController
extends RefCounted

## Финальный flow матча: draw, Fractality payoff, обычный result.

const Presenter := preload("res://scripts/ui/game_screen_presenter.gd")


static func start_finisher_payoff(screen) -> void:
	screen._play_dip()
	var winner: int = screen.game_state.game_won_by
	var loser: int = BoardLogic.PLAYER2 if winner == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
	var winner_character = screen.game_state.get_character_for_player(winner)
	var loser_character = screen.game_state.get_character_for_player(loser)
	var finisher_kind: String = fractality_kind_for_player(screen, winner)
	var winner_panel = panel_for_player(screen, winner)
	var loser_panel = panel_for_player(screen, loser)

	screen._ui_state = "finisher_playing"
	screen._finisher_match_run_id = screen._match_run_id
	screen._set_sticky_hint("UI_FINISHER_PLAYING", {
		"name": Presenter.character_display_name(winner_character),
	})
	screen._refresh_ui()
	winner_panel.set_finisher_state("winner", finisher_kind)
	loser_panel.set_finisher_state("loser", finisher_kind)
	screen.finisher_scene.play_finisher(winner_character, loser_character, side_for_player(loser))
	# «FRACTALITY!» announcer звучит здесь — после успешного паттерна, а не на win-beat.
	screen._audio.play_announcer(screen, "fractality_title")
	screen._audio.play_finisher(screen, winner_character, "finisher_impact")
	screen._audio.play_finisher(screen, winner_character, "finisher_victim_meow")
	screen.hud.show_hint("UI_FINISHER_PLAYING", {
		"name": Presenter.character_display_name(winner_character),
	})


static func apply_fractality_outcome(screen, success: bool) -> void:
	var winner: int = screen.game_state.game_won_by
	var loser: int = BoardLogic.PLAYER2 if winner == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
	var winner_character = screen.game_state.get_character_for_player(winner)
	var finisher_kind: String = fractality_kind_for_player(screen, winner)
	var winner_panel = panel_for_player(screen, winner)
	var loser_panel = panel_for_player(screen, loser)

	screen._refresh_ui()
	if success:
		screen._set_sticky_hint("UI_FRACTALITY_PAYOFF", {
			"name": Presenter.character_display_name(winner_character),
		})
		winner_panel.set_finisher_state("winner", finisher_kind)
		loser_panel.set_finisher_state("loser", finisher_kind)
		screen.hud.show_hint("UI_FRACTALITY_PAYOFF", {
			"name": Presenter.character_display_name(winner_character),
		})
		screen._audio.play_character(screen, winner_character, "voice_fractality")
	else:
		screen._set_sticky_hint("UI_FRACTALITY_PLAIN_WIN", {
			"name": Presenter.character_display_name(winner_character),
		})
		winner_panel.set_finisher_state("winner", "plain")
		loser_panel.set_finisher_state("loser", "plain")
		screen.hud.show_hint("UI_FRACTALITY_PLAIN_WIN", {
			"name": Presenter.character_display_name(winner_character),
		})
		screen._audio.play_character(screen, winner_character, "voice_win_plain")
	if screen.finisher_scene != null:
		screen.finisher_scene.hide_finisher()
	if success:
		# Финишер уже отыграл — сразу к result overlay.
		screen._play_dip()
		screen._show_result_overlay()
	else:
		# Провал Fractality получает короткий plain-win бит (винер скромно
		# торжествует, проигравший грустно умывается) перед result overlay.
		screen._ui_state = "match_ended"
		screen._schedule_plain_win_result_overlay()
	screen._fractality_winner = BoardLogic.EMPTY


static func handle_draw(screen) -> void:
	screen._play_dip()
	screen.ability_targeting = false
	screen._clear_sticky_hint()
	screen._ui_state = "match_ended"
	screen.game_state.game_active = false
	screen._refresh_ui()
	screen.draw_scene.show_draw(
		screen.game_state.get_character_for_player(BoardLogic.PLAYER1),
		screen.game_state.get_character_for_player(BoardLogic.PLAYER2))
	screen._audio.play_draw(screen, "milk_sip_loop")
	screen._audio.duck_music(screen, true)
	if screen.eye_blink != null:
		screen.eye_blink.start_blinking()
	screen.hud.show_draw()
	screen._schedule_draw_result_overlay()


static func hide_payoff_layers(screen) -> void:
	screen._finisher_match_run_id = -1
	if screen.finisher_scene != null:
		screen.finisher_scene.hide_finisher()
	if screen.draw_scene != null:
		screen.draw_scene.hide_draw()
	screen._hide_result_overlay()


static func handle_finisher_finished(screen) -> void:
	if screen._finisher_match_run_id != screen._match_run_id:
		return
	if screen._ui_state != "finisher_playing":
		return
	screen._schedule_fractality_result_overlay()


static func fractality_kind_for_player(screen, player: int) -> String:
	var character = screen.game_state.get_character_for_player(player)
	if character == null:
		return "spear"
	match character.ability_id:
		"freeze_board":
			return "freeze"
		"clear_horizontal_line":
			return "lightning"
		"erase_symbol":
			return "soul"
		_:
			return "spear"


static func panel_for_player(screen, player: int):
	return screen.player1_panel if player == BoardLogic.PLAYER1 else screen.player2_panel


static func side_for_player(player: int) -> String:
	return "left" if player == BoardLogic.PLAYER1 else "right"
