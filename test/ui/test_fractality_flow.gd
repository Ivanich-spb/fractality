extends "res://test/ui/ui_test_base.gd"

## Юнит-тесты FractalityFlow: исключение крайних столбцов из целей,
## порядок заполнения визуального таймера, дискретная step-модель.

var FractalityFlow = load("res://scripts/ui/fractality_flow.gd")


func test_generated_targets_exclude_edge_global_columns() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)

	# Генерация рандомизирована (shuffle), поэтому проверяем множество прогонов:
	# при старой логике крайняя клетка почти наверняка выпала бы хотя бы раз.
	var total := 0
	for _i: int in 40:
		flow.start(PLAYER1, FractalityFlow.CONTROL_HUMAN, 0)
		var targets: Array = flow.get_targets_for_test()
		flow.cancel()
		total += targets.size()
		for point: Vector2i in targets:
			var global_col := (point.x % 3) * 3 + (point.y % 3)
			assert_ne(global_col, 0, "Левый крайний столбец исключён из целей")
			assert_ne(global_col, 8, "Правый крайний столбец исключён из целей")

	assert_gt(total, 0, "Цели должны генерироваться")


func test_timer_cells_for_steps_fills_bottom_up_both_edge_columns() -> void:
	# Шаг 1 заполняет нижнюю строку обоих крайних столбцов.
	var step1: Array = FractalityFlow.timer_cells_for_steps(1)
	assert_eq(step1.size(), 2, "Каждый шаг заполняет 2 клетки (левый + правый столбец)")
	assert_true(step1.has(Vector2i(6, 6)), "Шаг 1, левый столбец — нижняя клетка (6,6)")
	assert_true(step1.has(Vector2i(8, 8)), "Шаг 1, правый столбец — нижняя клетка (8,8)")


func test_timer_cells_for_steps_full_nine_steps() -> void:
	var full: Array = FractalityFlow.timer_cells_for_steps(9)
	assert_eq(full.size(), 18, "9 шагов = 18 клеток (по 9 в каждом крайнем столбце)")
	assert_true(full.has(Vector2i(0, 0)), "Верхняя клетка левого столбца — (0,0)")
	assert_true(full.has(Vector2i(2, 2)), "Верхняя клетка правого столбца — (2,2)")
	for point: Vector2i in full:
		var global_col := (point.x % 3) * 3 + (point.y % 3)
		assert_true(global_col == 0 or global_col == 8,
			"Таймер заполняет только крайние столбцы")


func test_miss_advances_timer_one_step() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)
	flow.start(PLAYER1, FractalityFlow.CONTROL_HUMAN, 0)
	watch_signals(flow)

	# Кликаем заведомо не-целевую клетку (центр поля никогда не таймерный столбец).
	var miss := _first_non_fractality_target(flow.get_targets_for_test())
	flow.handle_cell_selected(miss.x, miss.y)

	assert_eq(flow.misses, 1, "Промах засчитан")
	assert_eq(flow.filled_steps, 1, "Промах двигает таймер на 1 клетку (пенальти = 1 cell)")
	assert_signal_emitted(flow, "target_missed")
	flow.cancel()


func test_filled_timer_cells_track_filled_steps() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)
	flow.filled_steps = 2
	var cells: Array = flow.filled_timer_cells()
	flow.cancel()

	assert_eq(cells.size(), 4, "2 шага = 4 клетки (2 на столбец)")
	assert_true(cells.has(Vector2i(6, 6)), "Шаг 1 левый — (6,6)")
	assert_true(cells.has(Vector2i(6, 3)), "Шаг 2 левый — (6,3)")


func test_nine_steps_finish_as_timeout() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)
	flow.start(PLAYER1, FractalityFlow.CONTROL_HUMAN, 0)
	watch_signals(flow)

	# Девять промахов заполняют таймер до конца и завершают челлендж.
	for _i: int in 9:
		var miss := _first_non_fractality_target(flow.get_targets_for_test())
		flow.handle_cell_selected(miss.x, miss.y)

	assert_false(flow.is_active(), "9 шагов = время вышло, челлендж завершён")
	assert_signal_emitted_with_parameters(flow, "finished", [false, "UI_FRACTALITY_TIMEOUT"])
