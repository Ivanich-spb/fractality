class_name MarkView
extends Control

## UI-only знак игрока. Рисуется кодом, чтобы MVP-эффекты не зависели от финальных sprite sheets.

const SpriteStripPlayerScript := preload("res://scripts/ui/sprite_strip_player.gd")
const PLAYER1 := 1
const PLAYER2 := 2
const CELL_MARK_STRIP_FPS := 8.0
const BOARD_CLAIM_STRIP_FPS := 2.0

var owner_player: int = 0
var symbol_style: String = ""
var accent_color: Color = Color("#f7f1de")
var large: bool = false
var _last_character = null
var _sprite_player
var _sprite_path: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_sprite_player()
	_refresh_size()


func configure(player: int, character = null, fallback_symbol: String = "") -> void:
	_ensure_sprite_player()
	owner_player = player
	_last_character = character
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
	_set_sprite_from_character()
	queue_redraw()


func set_large_mark(enabled: bool) -> void:
	large = enabled
	_refresh_size()
	_set_sprite_from_character()
	queue_redraw()


func get_mark_style() -> String:
	return symbol_style


func has_sprite_mark() -> bool:
	_ensure_sprite_player()
	return _sprite_player.is_using_strip()


func get_sprite_path_for_test() -> String:
	return _sprite_path


func get_sprite_fps_for_test() -> float:
	_ensure_sprite_player()
	return _sprite_player.get_fps_for_test() if _sprite_player.is_using_strip() else 0.0


func play_pop() -> void:
	if _sprite_player != null and _sprite_player.is_using_strip():
		_sprite_player.play_from_start()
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
	if _sprite_player != null and _sprite_player.is_using_strip():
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
	custom_minimum_size = Vector2(104, 104) if large else Vector2(34, 34)


func _ensure_sprite_player() -> void:
	if _sprite_player != null:
		return
	_sprite_player = SpriteStripPlayerScript.new()
	_sprite_player.name = "SpriteStripPlayer"
	_sprite_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sprite_player.visible = false
	add_child(_sprite_player)


func _set_sprite_from_character() -> void:
	_ensure_sprite_player()
	_sprite_path = ""
	if _last_character == null:
		_sprite_player.clear_strip()
		return
	var key := "mark_board_claim" if large else "mark_cell"
	var path := str(_last_character.sprite_refs.get(key, ""))
	var frame_size := Vector2i(128, 128) if large else Vector2i(32, 32)
	var should_loop := large
	var fps := BOARD_CLAIM_STRIP_FPS if large else CELL_MARK_STRIP_FPS
	if _sprite_player.load_strip(path, frame_size, 4, fps, should_loop):
		_sprite_path = path
	else:
		_sprite_player.clear_strip()
