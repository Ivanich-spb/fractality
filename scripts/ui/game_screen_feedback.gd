class_name GameScreenFeedback
extends RefCounted

## Реакции UI на события GameState: способности, invalid move, release active board.

const Presenter := preload("res://scripts/ui/game_screen_presenter.gd")


static func on_ability_used(screen, player: int, ability_id: String, target_board_idx: int) -> void:
	screen._audio.play_character(screen, screen.game_state.get_character_for_player(player), "ability_start")
	if screen.ability_targeting:
		screen._ui_state = "normal"
	var feedback_kind := _feedback_kind(ability_id)
	if ability_id == "freeze_board":
		screen._last_freeze_user_player = player
		screen._last_freeze_board_idx = target_board_idx
		var character = screen.game_state.get_character_for_player(player)
		var values := {
			"name": Presenter.character_display_name(character),
			"board": str(target_board_idx + 1),
		}
		screen._set_sticky_hint("UI_ABILITY_FREEZE_EVENT", values)
		screen._refresh_ui()
		screen.meta_board.get_board(target_board_idx).play_access_feedback(feedback_kind)
		screen.hud.show_hint("UI_ABILITY_FREEZE_EVENT", values)
		screen._show_center_banner("UI_ABILITY_FREEZE_EVENT", values, 3.0)
	else:
		screen.hud.show_ability_result(ability_id, target_board_idx)
		screen.meta_board.get_board(target_board_idx).play_access_feedback(feedback_kind)


static func _feedback_kind(ability_id: String) -> String:
	match ability_id:
		"freeze_board":
			return "freeze"
		"clear_horizontal_line":
			return "attention"
		"erase_symbol":
			return "soul"
		_:
			return "spear"


static func on_active_board_released(screen, reason: String, board_idx: int, _player: int) -> void:
	if reason != "frozen_board":
		return

	if screen._last_freeze_user_player != BoardLogic.EMPTY and screen._last_freeze_board_idx == board_idx:
		var character = screen.game_state.get_character_for_player(screen._last_freeze_user_player)
		var values := {
			"name": Presenter.character_display_name(character),
			"board": str(board_idx + 1),
		}
		screen._set_sticky_hint("UI_ABILITY_FREEZE_EVENT_ANY", values)
		screen.hud.show_hint("UI_ABILITY_FREEZE_EVENT_ANY", values)
	else:
		screen._set_sticky_hint("UI_HINT_FROZEN_ANY")
		screen.hud.show_hint("UI_HINT_FROZEN_ANY")
	if board_idx >= 0 and board_idx < 9:
		screen.meta_board.get_board(board_idx).play_access_feedback("freeze")


static func on_move_rejected(screen, reason: String, board_idx: int, _cell_idx: int) -> void:
	screen._audio.play_ui(screen, "invalid")
	match reason:
		"wrong_board":
			screen.onboarding.on_wrong_board(screen.game_state)
			var values := {
				"board": str(screen.game_state.active_board + 1),
			}
			if screen.onboarding.active and not screen.onboarding.hint_key.is_empty():
				screen.hud.show_hint(screen.onboarding.hint_key, screen.onboarding.hint_values)
			else:
				screen.hud.show_hint("UI_HINT_WRONG_BOARD", values)
			if screen.game_state.active_board >= 0 and screen.game_state.active_board < 9:
				screen.meta_board.get_board(screen.game_state.active_board).play_access_feedback("attention")
		"occupied_cell":
			screen.hud.show_hint("UI_HINT_OCCUPIED")
		"frozen_board":
			screen.hud.show_hint("UI_HINT_FROZEN")
			screen._show_center_banner("UI_HINT_FROZEN", {}, 1.5)
			if board_idx >= 0 and board_idx < 9:
				screen.meta_board.get_board(board_idx).play_access_feedback("freeze")
		"inactive_game":
			screen.hud.show_hint("UI_HINT_INACTIVE")
		_:
			screen.hud.show_hint("UI_HINT_INVALID")
