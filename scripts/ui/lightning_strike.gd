class_name LightningStrike
extends Control

## Процедурный горизонтальный разряд-молния поверх глобального ряда.
## Рисуется через _draw: зигзаг-ломаная с ветвями и bloom, быстрая двойная вспышка.
## Геометрия не зависит от спрайтов — чистая графика по переданным from/to.

const SEGMENTS := 14
## Максимальное вертикальное отклонение зигзага от прямой линии ряда.
const AMPLITUDE := 9.0
## Полная длительность вспышки (два быстрых удара).
const FLASH_TIME := 0.5
const CORE_COLOR := Color("#eaf6ff")
const GLOW_COLOR := Color("#39c6ff")

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _points: PackedVector2Array = PackedVector2Array()
var _branches: Array = []
var _alpha: float = 0.0
var _playing: bool = false
var _redraw_seed: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 90


## Запускает разряд между точками from и to (в локальных координатах слоя).
func strike(from: Vector2, to: Vector2) -> void:
	_from = from
	_to = to
	_regenerate()
	_alpha = 1.0
	_playing = true
	visible = true
	queue_redraw()
	if not is_inside_tree():
		return
	# Два удара: яркая вспышка → частичный спад → новая форма → угасание.
	var tween := create_tween()
	tween.tween_method(_set_alpha, 1.0, 0.25, FLASH_TIME * 0.35)
	tween.tween_callback(_regenerate)
	tween.tween_method(_set_alpha, 1.0, 0.0, FLASH_TIME * 0.65)
	tween.tween_callback(_finish)


func _set_alpha(value: float) -> void:
	_alpha = value
	queue_redraw()


func _finish() -> void:
	_playing = false
	visible = false
	queue_free()


## Перегенерирует ломаную и ветви — на концах отклонение нулевое (привязка к ряду),
## в середине максимальное (синусоидальная огибающая).
func _regenerate() -> void:
	var rng := RandomNumberGenerator.new()
	_redraw_seed += 1
	rng.seed = _redraw_seed * 7919 + 13

	_points = PackedVector2Array()
	for i: int in SEGMENTS + 1:
		var t := float(i) / float(SEGMENTS)
		var x := lerpf(_from.x, _to.x, t)
		var base_y := lerpf(_from.y, _to.y, t)
		var envelope := sin(t * PI)
		var dy := rng.randf_range(-AMPLITUDE, AMPLITUDE) * envelope
		_points.append(Vector2(x, base_y + dy))

	_branches.clear()
	for _b: int in 3:
		var idx := rng.randi_range(2, SEGMENTS - 2)
		var origin: Vector2 = _points[idx]
		var branch := PackedVector2Array()
		branch.append(origin)
		var dir := Vector2(rng.randf_range(-0.5, 0.5), 1.0 if rng.randf() > 0.5 else -1.0)
		var point := origin
		for _s: int in rng.randi_range(2, 4):
			point += dir * rng.randf_range(7.0, 15.0) \
				+ Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0))
			branch.append(point)
		_branches.append(branch)
	queue_redraw()


func _draw() -> void:
	if _points.size() < 2 or _alpha <= 0.0:
		return
	var glow := Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, GLOW_COLOR.a * _alpha)
	var halo := Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, GLOW_COLOR.a * _alpha * 0.35)
	var core := Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, _alpha)
	# Снизу вверх по толщине: широкое свечение → средний glow → тонкое яркое ядро.
	draw_polyline(_points, halo, 9.0, true)
	draw_polyline(_points, glow, 4.0, true)
	draw_polyline(_points, core, 1.6, true)
	for branch: PackedVector2Array in _branches:
		if branch.size() >= 2:
			draw_polyline(branch, Color(glow.r, glow.g, glow.b, glow.a * 0.5), 2.2, true)
			draw_polyline(branch, core, 1.0, true)


func is_playing_for_test() -> bool:
	return _playing


func get_points_for_test() -> PackedVector2Array:
	return _points


func finish_for_test() -> void:
	_finish()
