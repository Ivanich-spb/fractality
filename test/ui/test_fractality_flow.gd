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
