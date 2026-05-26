class_name StatsRecorder
extends RefCounted

## Чистый логгер статов. Не Node — живёт как поле в GameScreen,
## безопасен без сцены. profile_store инжектится извне; при null — no-op.

const MODE_PVP := 0  # GameState.Mode.PVP
const MODE_PVE := 1  # GameState.Mode.PVE
const PLAYER1 := 1  # BoardLogic.PLAYER1
const PLAYER2 := 2  # BoardLogic.PLAYER2

const STATS_SECTION := "stats"
const PER_CHAR_SECTION := "stats_by_character"

var profile_store: Node  # ProfileStoreNode; nullable.


func record_match_won(mode: int, winner_player: int, p1_character, p2_character) -> void:
	if profile_store == null:
		return
	_increment(STATS_SECTION, "matches_played", 1)
	_record_per_character_match(p1_character, p2_character, winner_player)

	if mode != MODE_PVE:
		return

	if winner_player == PLAYER1:
		_increment(STATS_SECTION, "wins", 1)
		var new_streak: int = int(profile_store.get_value(STATS_SECTION, "current_streak", 0)) + 1
		profile_store.set_value(STATS_SECTION, "current_streak", new_streak)
		var best: int = int(profile_store.get_value(STATS_SECTION, "best_streak", 0))
		if new_streak > best:
			profile_store.set_value(STATS_SECTION, "best_streak", new_streak)
	else:
		_increment(STATS_SECTION, "losses", 1)
		profile_store.set_value(STATS_SECTION, "current_streak", 0)


func record_match_draw(mode: int, p1_character, p2_character) -> void:
	if profile_store == null:
		return
	_increment(STATS_SECTION, "matches_played", 1)
	_record_per_character_match(p1_character, p2_character, 0)
	if mode == MODE_PVE:
		_increment(STATS_SECTION, "draws", 1)
		profile_store.set_value(STATS_SECTION, "current_streak", 0)


func record_fractality_success(_mode: int) -> void:
	if profile_store == null:
		return
	_increment(STATS_SECTION, "fractality_count", 1)


func _record_per_character_match(p1_character, p2_character, winner_player: int) -> void:
	var p1_id := _character_id(p1_character)
	var p2_id := _character_id(p2_character)
	if not p1_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_matches" % p1_id, 1)
	if not p2_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_matches" % p2_id, 1)
	if winner_player == PLAYER1 and not p1_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_wins" % p1_id, 1)
	elif winner_player == PLAYER2 and not p2_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_wins" % p2_id, 1)


func _increment(section: String, key: String, delta: int) -> void:
	var current: int = int(profile_store.get_value(section, key, 0))
	profile_store.set_value(section, key, current + delta)


func _character_id(character) -> String:
	if character == null:
		return ""
	if "internal_id" in character:
		return str(character.internal_id)
	return ""
