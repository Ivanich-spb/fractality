class_name TournamentRun
extends RefCounted

## Чистый state-machine турнирной лестницы.
## Не Node, не привязан к UI. Принимает упорядоченный список соперников;
## AI-кривая: последние два матча — HARD/EXTRA_HARD, всё до них — MEDIUM.

const AIPlayerScript := preload("res://scripts/core/ai_player.gd")

const SIDE_X := "x"
const SIDE_O := "o"

var side: String = SIDE_X
var player_character = null
var opponents: Array = []

var _index: int = 0
var _losses: int = 0
var _complete: bool = false


func start(player_side: String, fighter, opponent_list: Array) -> void:
	side = player_side
	player_character = fighter
	opponents = opponent_list.duplicate()
	_index = 0
	_losses = 0
	_complete = opponents.is_empty()


func current_opponent():
	if _complete or _index >= opponents.size():
		return null
	return opponents[_index]


func current_match_index() -> int:
	return _index


func total_matches() -> int:
	return opponents.size()


func current_ai_difficulty() -> int:
	# Финальный матч — EXTRA_HARD, предпоследний — HARD, остальное — MEDIUM.
	var remaining := opponents.size() - _index
	if remaining <= 1:
		return AIPlayerScript.Difficulty.EXTRA_HARD
	if remaining == 2:
		return AIPlayerScript.Difficulty.HARD
	return AIPlayerScript.Difficulty.MEDIUM


func advance(won: bool) -> void:
	if _complete:
		return
	if not won:
		_losses += 1
		_complete = true
		return
	_index += 1
	if _index >= opponents.size():
		_complete = true


func is_complete() -> bool:
	return _complete


func was_lost() -> bool:
	return _losses > 0


func is_undefeated() -> bool:
	return _complete and _losses == 0
