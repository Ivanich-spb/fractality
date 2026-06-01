class_name FinisherDemo
extends Node

## Demo-режим для записи killer finisher-GIF. На лупе форсит победу и авто-успех
## Fractality, чтобы проигрывался character-specific finisher, чередуя бойцов.
## Только для записи промо-материалов (скрыт за ?demo=finisher) — игровую логику
## и обычный flow не трогает.

var step_seconds: float = 0.5

var _screen
var _active: bool = false


func start(game_screen) -> void:
	_screen = game_screen
	_active = true
	_run()


func stop() -> void:
	_active = false


func is_running() -> bool:
	return _active


func _run() -> void:
	var winner := BoardLogic.PLAYER1
	while _ok():
		_screen.start_new_game()
		await _wait(step_seconds * 2.0)
		if not _ok():
			return
		# Форсируем победу → запускается Fractality (см. GameScreen._on_game_won).
		_screen._on_game_won(winner)
		await _wait(step_seconds * 3.0)
		if not _ok():
			return
		# Мгновенно решаем весь паттерн Fractality → success → finisher. Медленный
		# solving не нужен в killer-GIF: акцент на payoff (FRACTALITY + расправа).
		if _screen.is_fractality_active():
			for target: Vector2i in _screen.get_fractality_targets_for_test():
				if not _ok():
					return
				_screen.handle_fractality_cell_selected(target.x, target.y)
		# Не форсируем завершение: даём character-specific finisher проиграться
		# естественно и побыть на экране (это и есть killer-момент для GIF).
		await _wait(step_seconds * 9.0)
		# Чередуем победителя: Scorched Paw (X) и Sub-Furro (O) показывают разные finisher.
		winner = BoardLogic.PLAYER2 if winner == BoardLogic.PLAYER1 else BoardLogic.PLAYER1


func _ok() -> bool:
	return _active and is_inside_tree() and is_instance_valid(_screen)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(0.01, seconds)).timeout
