class_name MarkView
extends Control

## UI-only знак игрока. Рисуется кодом, чтобы MVP-эффекты не зависели от финальных sprite sheets.

const PLAYER1 := 1
const PLAYER2 := 2

var owner_player: int = 0
var symbol_style: String = ""
var accent_color: Color = Color("#f7f1de")
var large: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_size()


func configure(player: int, character = null, fallback_symbol: String = "") -> void:
	owner_player = player
	if character != null:
		symbol_style = character.symbol_style
		accent_color = character.color
	elif fallback_symbol == "X" or player == PLAYER1:
		symbol_style = "hook_flame"
		accent_color = Color("#ff5a3d")
	elif fallback_symbol == "O" or player == PLAYER2:
		symbol_style = "ice_mask"
		accent_color = Color("#4dd8ff")
	else:
		symbol_style = ""
		accent_color = Color("#f7f1de")
	queue_redraw()


func set_large_mark(enabled: bool) -> void:
	large = enabled
	_refresh_size()
	queue_redraw()


func get_mark_style() -> String:
	return symbol_style


func play_pop() -> void:
	pivot_offset = size * 0.5
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.07)
	tween.parallel().tween_property(self, "modulate", Color("#ffffff"), 0.07)
	tween.tween_property(self, "scale", Vector2.ONE, 0.10)
	tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.10)


func _draw() -> void:
	if owner_player == 0 or symbol_style.is_empty():
		return

	var pad := 6.0 if large else 4.0
	var stroke := 7.0 if large else 3.0
	var rect := Rect2(Vector2(pad, pad), size - Vector2(pad * 2.0, pad * 2.0))
	if symbol_style == "ice_mask":
		_draw_frost_o(rect, stroke)
	else:
		_draw_ember_x(rect, stroke)


func _draw_ember_x(rect: Rect2, stroke: float) -> void:
	var glow := Color(accent_color.r, accent_color.g, accent_color.b, 0.26)
	draw_line(rect.position, rect.position + rect.size, glow, stroke + 4.0)
	draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), glow, stroke + 4.0)
	draw_line(rect.position, rect.position + rect.size, accent_color, stroke)
	draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), accent_color, stroke)
	var hook_start := Vector2(rect.end.x - rect.size.x * 0.26, rect.end.y)
	var hook_end := Vector2(rect.end.x, rect.end.y - rect.size.y * 0.22)
	draw_line(hook_start, hook_end, Color("#ffd08a"), max(1.0, stroke * 0.45))


func _draw_frost_o(rect: Rect2, stroke: float) -> void:
	var center := rect.position + rect.size * 0.5
	var radius: float = min(rect.size.x, rect.size.y) * 0.42
	var glow := Color(accent_color.r, accent_color.g, accent_color.b, 0.26)
	draw_arc(center, radius, 0.0, TAU, 36, glow, stroke + 4.0)
	draw_arc(center, radius, 0.0, TAU, 36, accent_color, stroke)
	draw_arc(center, radius * 0.66, -0.7, 1.0, 12, Color("#d8fbff"), max(1.0, stroke * 0.42))
	for angle: float in [0.0, TAU * 0.25, TAU * 0.5, TAU * 0.75]:
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * (radius * 0.82), center + dir * (radius * 1.13),
			Color("#d8fbff"), max(1.0, stroke * 0.34))


func _refresh_size() -> void:
	custom_minimum_size = Vector2(64, 64) if large else Vector2(22, 22)
