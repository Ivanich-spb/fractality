class_name TournamentController
extends Control

## Оркестрирует Tournament-прогон: владеет TournamentRun и (опционально) GameScreen,
## принимает on_match_won/on_match_lost из вызывающего слоя, пишет records в ProfileStore.
##
## Сигналы:
## - match_changed: после успешного advance — текущий opponent сменился.
## - run_finished(was_lost, undefeated): прогон закончился (winning streak или поражение).

signal match_changed
signal run_finished(was_lost: bool, undefeated: bool)

const TournamentRunScript := preload("res://scripts/ui/tournament_run.gd")

var profile_store: Node  # nullable; если null — records не пишутся.
var run: TournamentRun


func start(side: String, fighter, opponents: Array) -> void:
	run = TournamentRunScript.new()
	run.start(side, fighter, opponents)


func get_current_opponent():
	return run.current_opponent() if run != null else null


func get_current_ai_difficulty() -> int:
	if run == null:
		return 0
	return run.current_ai_difficulty()


func get_player_character():
	return run.player_character if run != null else null


func get_side() -> String:
	return run.side if run != null else ""


func is_run_complete() -> bool:
	return run != null and run.is_complete()


func on_match_won() -> void:
	if run == null or run.is_complete():
		return
	run.advance(true)
	if run.is_complete():
		_finish()
	else:
		match_changed.emit()


func on_match_lost() -> void:
	if run == null or run.is_complete():
		return
	run.advance(false)
	_finish()


func _finish() -> void:
	if not run.was_lost():
		_write_completion_records()
	run_finished.emit(run.was_lost(), run.is_undefeated())


func _write_completion_records() -> void:
	if profile_store == null or run == null:
		return
	var prefix := run.side
	profile_store.set_value("tournament", "%s_completed" % prefix, true)
	if run.is_undefeated():
		profile_store.set_value("tournament", "%s_undefeated" % prefix, true)
