class_name FractalityFlow
extends Node

signal started()
signal target_marked(point: Vector2i)
signal target_missed(point: Vector2i)
signal timer_changed(remaining: float)
signal finished(success: bool, reason_key: String)

const CONTROL_HUMAN := "human"
const CONTROL_AI_AUTO := "ai_auto"
const TIME_LIMIT := 10.0
const TARGET_COUNT := 8
## Штраф времени за неверный клик — промах не убивает мгновенно.
const MISS_PENALTY := 2.0
## Шаг постепенного появления подсвеченных клеток (визуальный stagger).
const REVEAL_INTERVAL := 0.07
## Дискретный таймер Fractality: 9 шагов = 9 «секунд» заполнения крайних столбцов.
const TIMER_STEPS := 9

var ai_click_delay: float = 0.3

var winner: int = BoardLogic.EMPTY
var control_mode: String = CONTROL_HUMAN
var targets: Array[Vector2i] = []
var clicked: Array[Vector2i] = []
var remaining: float = TIME_LIMIT
var misses: int = 0

var _active: bool = false
var _started_msec: int = 0
var _timer: Timer
var _run_id: int = 0
var _forced_ai_result: int = -1
var _penalty_seconds: float = 0.0
var _revealed_count: int = 0


func start(new_winner: int, new_control_mode: String, difficulty: int) -> void:
	cancel()
	winner = new_winner
	control_mode = new_control_mode
	targets = _generate_targets()
	clicked.clear()
	remaining = TIME_LIMIT
	_active = true
	_run_id += 1
	var run_id := _run_id
	started.emit()
	timer_changed.emit(remaining)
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
	remaining = TIME_LIMIT
	misses = 0
	_penalty_seconds = 0.0
	_revealed_count = 0


func is_active() -> bool:
	return _active


## Клетки, уже показанные игроку (постепенный stagger-вывод).
func revealed_targets() -> Array[Vector2i]:
	return targets.slice(0, _revealed_count)


func handle_cell_selected(board_idx: int, cell_idx: int) -> bool:
	if not _active:
		return false
	if control_mode == CONTROL_AI_AUTO:
		timer_changed.emit(remaining)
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


func _accept_target(point: Vector2i) -> bool:
	if not targets.has(point) or clicked.has(point):
		_register_miss(point)
		return false

	clicked.append(point)
	target_marked.emit(point)
	if clicked.size() >= targets.size():
		_finish(true, "UI_FRACTALITY_SUCCESS")
	else:
		timer_changed.emit(remaining)
	return true


## Неверный клик не завершает Fractality мгновенно: списываем время и продолжаем.
func _register_miss(point: Vector2i) -> void:
	if not _active:
		return
	misses += 1
	_penalty_seconds += MISS_PENALTY
	target_missed.emit(point)
	_recompute_remaining()
	if remaining <= 0.0:
		_finish(false, "UI_FRACTALITY_TIMEOUT")
	else:
		timer_changed.emit(remaining)


func _recompute_remaining() -> void:
	var elapsed := float(Time.get_ticks_msec() - _started_msec) / 1000.0
	remaining = max(0.0, TIME_LIMIT - elapsed - _penalty_seconds)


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
	_started_msec = Time.get_ticks_msec()
	_timer = Timer.new()
	_timer.wait_time = 0.1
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
	var elapsed := float(Time.get_ticks_msec() - _started_msec) / 1000.0
	_revealed_count = min(targets.size(), int(elapsed / REVEAL_INTERVAL) + 1)
	remaining = max(0.0, TIME_LIMIT - elapsed - _penalty_seconds)
	timer_changed.emit(remaining)
	if remaining <= 0.0:
		_finish(false, "UI_FRACTALITY_TIMEOUT")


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
