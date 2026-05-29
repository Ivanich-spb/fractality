class_name FractalityFlow
extends Node

signal started()
signal target_marked(point: Vector2i)
signal target_missed(point: Vector2i)
signal fill_advanced(filled: int)
signal finished(success: bool, reason_key: String)

const CONTROL_HUMAN := "human"
const CONTROL_AI_AUTO := "ai_auto"
const TARGET_COUNT := 8
## Дискретный таймер Fractality: 9 шагов = 9 «секунд» заполнения крайних столбцов.
const TIMER_STEPS := 9
## Интервал заполнения одной клетки таймера.
const TICK_SECONDS := 1.0
## Последние N шагов сопровождаются звуковым тиком.
const LAST_STEPS_WARN := 3

var ai_click_delay: float = 0.3

var winner: int = BoardLogic.EMPTY
var control_mode: String = CONTROL_HUMAN
var targets: Array[Vector2i] = []
var clicked: Array[Vector2i] = []
var filled_steps: int = 0
var misses: int = 0

var _active: bool = false
var _timer: Timer
var _run_id: int = 0
var _forced_ai_result: int = -1


func start(new_winner: int, new_control_mode: String, difficulty: int) -> void:
	cancel()
	winner = new_winner
	control_mode = new_control_mode
	targets = _generate_targets()
	clicked.clear()
	filled_steps = 0
	_active = true
	_run_id += 1
	var run_id := _run_id
	started.emit()
	fill_advanced.emit(filled_steps)
	_start_timer()
	if control_mode == CONTROL_AI_AUTO:
		call_deferred("_run_ai_auto", run_id, difficulty)


func cancel() -> void:
	_run_id += 1
	_stop_timer()
	_active = false
	winner = BoardLogic.EMPTY
	control_mode = CONTROL_HUMAN
	targets.clear()
	clicked.clear()
	filled_steps = 0
	misses = 0


func is_active() -> bool:
	return _active


## Все цели показываются сразу при старте (таймер теперь визуальный, без stagger).
func revealed_targets() -> Array[Vector2i]:
	return targets.duplicate()


func handle_cell_selected(board_idx: int, cell_idx: int) -> bool:
	if not _active:
		return false
	if control_mode == CONTROL_AI_AUTO:
		fill_advanced.emit(filled_steps)
		return false
	if board_idx < 0 or board_idx > 8 or cell_idx < 0 or cell_idx > 8:
		return false

	return _accept_target(Vector2i(board_idx, cell_idx))


func finish_timeout_for_test() -> void:
	if _active:
		_finish(false, "UI_FRACTALITY_TIMEOUT")


func set_ai_forced_result_for_test(success: bool) -> void:
	_forced_ai_result = 1 if success else 0


func is_ai_auto() -> bool:
	return _active and control_mode == CONTROL_AI_AUTO


func get_targets_for_test() -> Array[Vector2i]:
	return targets.duplicate()


func get_clicked_for_test() -> Array[Vector2i]:
	return clicked.duplicate()


func get_filled_steps_for_test() -> int:
	return filled_steps


## Клетки таймера, заполненные к текущему filled_steps.
func filled_timer_cells() -> Array[Vector2i]:
	return timer_cells_for_steps(filled_steps)


func _accept_target(point: Vector2i) -> bool:
	if not targets.has(point) or clicked.has(point):
		_register_miss(point)
		return false

	clicked.append(point)
	target_marked.emit(point)
	if clicked.size() >= targets.size():
		_finish(true, "UI_FRACTALITY_SUCCESS")
	return true


## Неверный клик не завершает Fractality мгновенно: «съедает» одну клетку таймера.
func _register_miss(point: Vector2i) -> void:
	if not _active:
		return
	misses += 1
	target_missed.emit(point)
	_advance_fill(true)


## Двигает визуальный таймер на одну клетку. Промах перезапускает интервал,
## чтобы следующий естественный тик был через полную «секунду».
func _advance_fill(restart_interval: bool = false) -> void:
	if not _active:
		return
	filled_steps += 1
	if filled_steps >= TIMER_STEPS:
		filled_steps = TIMER_STEPS
		_finish(false, "UI_FRACTALITY_TIMEOUT")
		return
	if restart_interval and _timer != null and is_instance_valid(_timer):
		_timer.start()
	fill_advanced.emit(filled_steps)


func _finish(success: bool, reason_key: String) -> void:
	if not _active:
		return
	_stop_timer()
	_run_id += 1
	_active = false
	finished.emit(success, reason_key)


func _start_timer() -> void:
	if not is_inside_tree():
		return
	_stop_timer()
	_timer = Timer.new()
	_timer.wait_time = TICK_SECONDS
	_timer.one_shot = false
	_timer.timeout.connect(_on_timer_tick)
	add_child(_timer)
	_timer.start()


func _stop_timer() -> void:
	if _timer != null:
		if is_instance_valid(_timer):
			_timer.stop()
			_timer.queue_free()
		_timer = null


func _on_timer_tick() -> void:
	if not _active:
		_stop_timer()
		return
	_advance_fill(false)


func _run_ai_auto(run_id: int, difficulty: int) -> void:
	if not _is_run_active(run_id):
		return

	var should_succeed := _should_ai_succeed(difficulty)
	if not should_succeed:
		var visible_steps: int = min(4, max(1, targets.size() - 1))
		for i: int in visible_steps:
			await get_tree().create_timer(ai_click_delay).timeout
			if not _is_run_active(run_id):
				return
			_accept_target(targets[i])
		await get_tree().create_timer(ai_click_delay).timeout
		if _is_run_active(run_id):
			_finish(false, "UI_FRACTALITY_WRONG")
		return

	for point: Vector2i in targets.duplicate():
		await get_tree().create_timer(ai_click_delay).timeout
		if not _is_run_active(run_id):
			return
		_accept_target(point)


func _is_run_active(run_id: int) -> bool:
	return is_inside_tree() and _active and _run_id == run_id


func _should_ai_succeed(difficulty: int) -> bool:
	if _forced_ai_result >= 0:
		return _forced_ai_result == 1
	match difficulty:
		AIPlayer.Difficulty.EASY:
			return randf() <= 0.4
		AIPlayer.Difficulty.HARD:
			return randf() <= 0.8
		AIPlayer.Difficulty.EXTRA_HARD:
			return randf() <= 0.95
		_:
			return randf() <= 0.6


func _generate_targets() -> Array[Vector2i]:
	var available: Array[int] = []
	for flat_idx: int in 81:
		var board_idx := int(flat_idx / 9)
		var cell_idx := flat_idx % 9
		# Крайние глобальные столбцы заняты визуальным таймером — исключаем из целей.
		if _is_edge_timer_column(board_idx, cell_idx):
			continue
		available.append(flat_idx)
	available.shuffle()

	var generated: Array[Vector2i] = []
	for i: int in min(TARGET_COUNT, available.size()):
		var flat_idx: int = available[i]
		generated.append(Vector2i(int(flat_idx / 9), flat_idx % 9))
	return generated


## Крайние глобальные столбцы поля 9×9 (global_col 0 — левый, 8 — правый).
static func _is_edge_timer_column(board_idx: int, cell_idx: int) -> bool:
	var global_col := (board_idx % 3) * 3 + (cell_idx % 3)
	return global_col == 0 or global_col == 8


## Чистый порядок заполнения визуального таймера: по 2 клетки за шаг
## (левый global_col 0 + правый global_col 8), снизу (global_row 8) вверх (0).
static func timer_cells_for_steps(steps: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var capped := clampi(steps, 0, TIMER_STEPS)
	for s: int in range(1, capped + 1):
		var gr := TIMER_STEPS - s
		# co = 0 — левый столбец, co = 2 — правый.
		for co: int in [0, 2]:
			var board_idx := int(gr / 3) * 3 + co
			var cell_idx := (gr % 3) * 3 + co
			cells.append(Vector2i(board_idx, cell_idx))
	return cells
