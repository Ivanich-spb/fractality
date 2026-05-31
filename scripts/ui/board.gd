class_name Board
extends PanelContainer

## Визуальная малая доска 3x3.
## Делегирует клики наверх и хранит только отображаемое состояние.

signal cell_selected(board_idx: int, cell_idx: int)

const EMPTY := 0
const PLAYER1 := 1
const PLAYER2 := 2
const CellScene := preload("res://scenes/game/cell.tscn")
const MarkViewScript := preload("res://scripts/ui/mark_view.gd")
const SpriteStripPlayerScript := preload("res://scripts/ui/sprite_strip_player.gd")
const FROZEN_OVERLAY_STRIP := "res://assets/sprites/effects/sub_zero_frozen_board_v5.png"
const SPEAR_FEEDBACK_OVERLAY_STRIP := "res://assets/sprites/effects/scorpion_spear_target_board.png"
const SOUL_FEEDBACK_OVERLAY_STRIP := "res://assets/sprites/effects/shang_tsung_soul_erase_v2.png"
const LIGHTNING_FEEDBACK_OVERLAY_STRIP := "res://assets/sprites/effects/raiden_lightning_line_v1.png"
const FROZEN_OVERLAY_FPS := 1.4
const SPEAR_FEEDBACK_FPS := 1.6
const SOUL_FEEDBACK_FPS := 1.4
const LIGHTNING_FEEDBACK_FPS := 1.8

var board_idx: int = -1
var winner_player: int = EMPTY
var cells: Array[Button] = []

var _active_highlighted: bool = false
var _access_state: String = "normal"
var _feedback_kind: String = ""
var _last_feedback_kind: String = ""
var _fractality_selectable: bool = false
var _fractality_mode: bool = false
## Held spear-цепь: висит, пока доска остаётся целью redirect соперника.
var _spear_target_held: bool = false
var _ability_target_kind: String = ""
var _ability_target_cells: Array[int] = []
var _grid: GridContainer
var _winner_badge: Label
var _winner_overlay
var _frozen_overlay
var _feedback_overlay
var _state_outline: Panel
var _line_overlay_layer: MarginContainer
var _line_target_rows: Array[ColorRect] = []
var _frozen_pulse_tween: Tween


func _ready() -> void:
	_ensure_layout()
	_refresh_style()


func setup(new_board_idx: int) -> void:
	board_idx = new_board_idx
	_ensure_layout()
	for i: int in cells.size():
		cells[i].setup(board_idx, i)


func reset_board() -> void:
	winner_player = EMPTY
	_feedback_kind = ""
	_last_feedback_kind = ""
	_fractality_mode = false
	_spear_target_held = false
	_ability_target_kind = ""
	_ability_target_cells.clear()
	_ensure_layout()
	_winner_badge.text = ""
	_winner_badge.visible = false
	_winner_overlay.visible = false
	_line_overlay_layer.visible = false
	set_fractality_selectable(false)
	for cell: Button in cells:
		cell.reset_cell()
	set_active_highlight(false)
	set_access_state("normal")


func set_cell_owner(cell_idx: int, player: int, character = null) -> void:
	_ensure_layout()
	if _fractality_mode:
		return
	if cell_idx < 0 or cell_idx >= cells.size():
		return
	cells[cell_idx].set_cell_owner(player, character)


func mark_winner(player: int, character = null) -> void:
	winner_player = player
	_ensure_layout()
	_winner_badge.text = _player_label(player)
	_winner_badge.visible = false
	if player == EMPTY:
		_winner_overlay.visible = false
	else:
		_ability_target_kind = ""
		_ability_target_cells.clear()
		_line_overlay_layer.visible = false
		_winner_overlay.configure(player, character, _player_label(player))
		_winner_overlay.visible = true
	for cell: Button in cells:
		if player != EMPTY:
			cell.set_ability_target_state("", false)
		cell.disabled = player != EMPTY
	_refresh_style()


func play_winner_mark_feedback() -> void:
	_ensure_layout()
	if _winner_overlay.visible:
		_winner_overlay.play_pop()


func set_active_highlight(active: bool) -> void:
	_active_highlighted = active
	_refresh_style()


func set_access_state(state: String) -> void:
	if not ["normal", "dimmed", "targetable", "ghost_target", "frozen"].has(state):
		state = "normal"
	_access_state = state
	_refresh_style()


func set_fractality_selectable(selectable: bool) -> void:
	_fractality_selectable = selectable
	mouse_filter = Control.MOUSE_FILTER_STOP if selectable else Control.MOUSE_FILTER_PASS


func set_fractality_mode(enabled: bool, targets: Array = [], clicked: Array = [],
		player: int = EMPTY, character = null, timer_cells: Array = []) -> void:
	_ensure_layout()
	_fractality_mode = enabled
	_ability_target_kind = ""
	_ability_target_cells.clear()
	_line_overlay_layer.visible = false
	_winner_badge.visible = false
	_winner_overlay.visible = false
	set_fractality_selectable(false)
	for cell_idx: int in cells.size():
		var point := Vector2i(board_idx, cell_idx)
		if enabled:
			cells[cell_idx].set_fractality_state(targets.has(point), clicked.has(point),
				player, character, timer_cells.has(point))
		else:
			cells[cell_idx].clear_fractality_state()
	_refresh_style()


func set_ability_cell_targets(kind: String, target_cells: Array[int]) -> void:
	_ensure_layout()
	if not ["line", "erase"].has(kind) or winner_player != EMPTY:
		kind = ""
		target_cells = []
	_ability_target_kind = kind
	_ability_target_cells = target_cells.duplicate()
	_line_overlay_layer.visible = kind == "line" and not _ability_target_cells.is_empty()
	_sync_line_target_rows()
	for cell_idx: int in cells.size():
		cells[cell_idx].set_ability_target_state(kind, _ability_target_cells.has(cell_idx))
	_refresh_style()


const SPEAR_SOUL_FEEDBACK_DURATION := 0.8
const LIGHTNING_FEEDBACK_DURATION := 1.0


func play_access_feedback(kind: String) -> void:
	if not ["active", "attention", "freeze", "spear", "soul", "lightning"].has(kind):
		return
	_feedback_kind = kind
	_last_feedback_kind = kind
	_refresh_style()
	if not is_inside_tree():
		return
	# spear/soul: sprite-strip играет, и через таймаут чистим, чтобы зелёный/
	# огненный border не висел до следующего хода (bug 2026-05-26).
	if ["spear", "soul"].has(kind):
		var t := create_tween()
		t.tween_interval(SPEAR_SOUL_FEEDBACK_DURATION)
		t.tween_callback(_clear_access_feedback)
		return
	# lightning: даём strip'у видимый цикл (~1 сек), иначе flash 0.2 сек
	# незаметен глазу. Modulate-pulse + длинный interval до cleanup.
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color("#ffffff"), 0.06)
	tween.tween_property(self, "modulate", Color.WHITE, 0.14)
	tween.tween_interval(maxf(LIGHTNING_FEEDBACK_DURATION - 0.2, 0.0))
	tween.tween_callback(_clear_access_feedback)


func is_active_highlighted() -> bool:
	return _active_highlighted


func get_access_state() -> String:
	return _access_state


func is_fractality_mode_for_test() -> bool:
	return _fractality_mode


func get_last_feedback_kind() -> String:
	return _last_feedback_kind


func clear_access_feedback() -> void:
	_clear_access_feedback()


func has_winner_badge() -> bool:
	_ensure_layout()
	return _winner_badge.visible and not _winner_badge.text.is_empty()


func has_winner_overlay() -> bool:
	_ensure_layout()
	return _winner_overlay.visible


func get_winner_overlay_style() -> String:
	_ensure_layout()
	return _winner_overlay.get_mark_style() if _winner_overlay.visible else ""


func has_winner_sprite_mark() -> bool:
	_ensure_layout()
	return _winner_overlay.has_sprite_mark() if _winner_overlay.visible else false


func get_winner_sprite_path_for_test() -> String:
	_ensure_layout()
	return _winner_overlay.get_sprite_path_for_test() if _winner_overlay.visible else ""


func get_winner_sprite_fps_for_test() -> float:
	_ensure_layout()
	return _winner_overlay.get_sprite_fps_for_test() if _winner_overlay.visible else 0.0


func has_frozen_overlay_for_test() -> bool:
	_ensure_layout()
	return _frozen_overlay.visible and _frozen_overlay.strip_path == FROZEN_OVERLAY_STRIP


func get_frozen_overlay_sprite_path_for_test() -> String:
	_ensure_layout()
	return _frozen_overlay.strip_path if _frozen_overlay.visible else ""


func has_feedback_overlay_for_test() -> bool:
	_ensure_layout()
	return _feedback_overlay.visible


func get_feedback_overlay_sprite_path_for_test() -> String:
	_ensure_layout()
	return _feedback_overlay.strip_path if _feedback_overlay.visible else ""


func get_cell(cell_idx: int) -> Button:
	_ensure_layout()
	return cells[cell_idx]


func get_ability_target_cells_for_test() -> Array[int]:
	return _ability_target_cells.duplicate()


func get_ability_target_kind_for_test() -> String:
	return _ability_target_kind


func get_visible_line_target_rows_for_test() -> Array[int]:
	var result: Array[int] = []
	for row_idx: int in _line_target_rows.size():
		if _line_target_rows[row_idx].visible:
			result.append(row_idx)
	return result


func _ensure_layout() -> void:
	if _grid != null:
		return

	custom_minimum_size = Vector2(101, 101)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 5)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_right", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	add_child(margin)

	_winner_overlay = MarkViewScript.new()
	_winner_overlay.name = "WinnerOverlay"
	_winner_overlay.set_large_mark(true)
	_winner_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_winner_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_winner_overlay.visible = false
	_winner_overlay.z_index = 60
	add_child(_winner_overlay)

	_winner_badge = Label.new()
	_winner_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_winner_badge.visible = false
	_winner_badge.add_theme_font_size_override("font_size", 10)
	add_child(_winner_badge)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 3)
	margin.add_child(_grid)

	for i: int in 9:
		var cell: Button = CellScene.instantiate()
		cell.setup(board_idx, i)
		cell.cell_selected.connect(_on_cell_selected)
		cells.append(cell)
		_grid.add_child(cell)

	_frozen_overlay = SpriteStripPlayerScript.new()
	_frozen_overlay.name = "FrozenOverlay"
	_frozen_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frozen_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frozen_overlay.modulate = Color(1, 1, 1, 0.82)
	_frozen_overlay.visible = false
	_frozen_overlay.z_index = 6
	add_child(_frozen_overlay)

	_feedback_overlay = SpriteStripPlayerScript.new()
	_feedback_overlay.name = "FeedbackOverlay"
	_feedback_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feedback_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_overlay.modulate = Color(1, 1, 1, 0.64)
	_feedback_overlay.visible = false
	_feedback_overlay.z_index = 8
	add_child(_feedback_overlay)

	_state_outline = Panel.new()
	_state_outline.name = "StateOutline"
	_state_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_state_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state_outline.z_index = 70
	add_child(_state_outline)

	_line_overlay_layer = MarginContainer.new()
	_line_overlay_layer.name = "LineTargetOverlay"
	_line_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_overlay_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line_overlay_layer.add_theme_constant_override("margin_left", 5)
	_line_overlay_layer.add_theme_constant_override("margin_top", 5)
	_line_overlay_layer.add_theme_constant_override("margin_right", 5)
	_line_overlay_layer.add_theme_constant_override("margin_bottom", 5)
	_line_overlay_layer.visible = false
	_line_overlay_layer.z_index = 2
	add_child(_line_overlay_layer)

	var line_rows := VBoxContainer.new()
	line_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_rows.add_theme_constant_override("separation", 3)
	_line_overlay_layer.add_child(line_rows)

	for row_idx: int in 3:
		var row := ColorRect.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.color = Color(0.35, 0.92, 1.0, 0.16)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.visible = false
		_line_target_rows.append(row)
		line_rows.add_child(row)


func _on_cell_selected(selected_board_idx: int, selected_cell_idx: int) -> void:
	cell_selected.emit(selected_board_idx, selected_cell_idx)


func _gui_input(event: InputEvent) -> void:
	if not _fractality_selectable:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			cell_selected.emit(board_idx, -1)
			accept_event()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			cell_selected.emit(board_idx, -1)
			accept_event()


## Held spear-цель: цепь держится на доске, пока активно действие redirect
## (от каста до хода соперника). Не одноразовая вспышка, поэтому управляется
## отдельным флагом и переживает clear_access_feedback.
func set_spear_target(active: bool) -> void:
	if _spear_target_held == active:
		return
	_spear_target_held = active
	_ensure_layout()
	_refresh_style()


func _clear_access_feedback() -> void:
	_feedback_kind = ""
	# visible не трогаем напрямую: _sync_feedback_overlay сам решит, показывать ли
	# overlay (held spear-цепь должна остаться, soul/spear-вспышка — погаснуть).
	_refresh_style()


func _refresh_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = _state_bg_color()
	style.border_color = Color(0, 0, 0, 0)
	var border_width := 0
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	var outline := StyleBoxFlat.new()
	outline.bg_color = Color(0, 0, 0, 0)
	outline.border_color = _state_border_color()
	var outline_width := 0
	if _access_state == "frozen":
		outline_width = 4
	elif _active_highlighted or ["targetable", "ghost_target"].has(_access_state):
		outline_width = 3
	outline.set_border_width_all(outline_width)
	outline.set_corner_radius_all(0)
	if _state_outline != null:
		_state_outline.visible = outline_width > 0 or not _feedback_kind.is_empty()
		_state_outline.add_theme_stylebox_override("panel", outline)

	if _winner_badge != null:
		_winner_badge.add_theme_color_override("font_color", _player_color(winner_player))
	_sync_frozen_overlay()
	_sync_feedback_overlay()
	_sync_frozen_pulse()


func _sync_feedback_overlay() -> void:
	if _feedback_overlay == null:
		return
	# Lightning исключён: его sprite-strip рисует молнию в центре 128×128 кадра,
	# а в очищаемом ряду она должна быть на верхней/средней/нижней — overlay
	# вводит в заблуждение. Row-индикацию обеспечивает cell-level feedback
	# (yellow border + pulse на 9 клетках реального глобального ряда) +
	# yellow border вокруг 3 малых досок meta-row.
	# Held spear-цепь (_spear_target_held) показывает spear-strip, пока действует
	# redirect; одноразовые spear/soul-вспышки — пока держится _feedback_kind.
	var kind := ""
	if not _fractality_mode:
		if ["spear", "soul"].has(_feedback_kind):
			kind = _feedback_kind
		elif _spear_target_held:
			kind = "spear"
	if kind != "":
		var was_hidden: bool = not _feedback_overlay.visible
		var strip_path := SPEAR_FEEDBACK_OVERLAY_STRIP
		var fps := SPEAR_FEEDBACK_FPS
		if kind == "soul":
			strip_path = SOUL_FEEDBACK_OVERLAY_STRIP
			fps = SOUL_FEEDBACK_FPS
		if _feedback_overlay.strip_path != strip_path:
			_feedback_overlay.load_strip(strip_path, Vector2i(128, 128), 4, fps, true)
		_feedback_overlay.visible = not _feedback_overlay.strip_path.is_empty()
		if was_hidden and _feedback_overlay.visible:
			_feedback_overlay.play_from_start()
	else:
		_feedback_overlay.visible = false


func _sync_line_target_rows() -> void:
	for row_idx: int in _line_target_rows.size():
		var row_has_targets := false
		for local_col: int in 3:
			if _ability_target_cells.has(row_idx * 3 + local_col):
				row_has_targets = true
				break
		_line_target_rows[row_idx].visible = _ability_target_kind == "line" and row_has_targets


func _sync_frozen_overlay() -> void:
	if _frozen_overlay == null:
		return
	if _access_state == "frozen" and not _fractality_mode:
		var was_hidden: bool = not _frozen_overlay.visible
		if _frozen_overlay.strip_path != FROZEN_OVERLAY_STRIP:
			_frozen_overlay.load_strip(FROZEN_OVERLAY_STRIP, Vector2i(128, 128), 4,
				FROZEN_OVERLAY_FPS, true)
		_frozen_overlay.visible = not _frozen_overlay.strip_path.is_empty()
		if was_hidden and _frozen_overlay.visible:
			_frozen_overlay.play_from_start()
	else:
		_frozen_overlay.visible = false


func _state_bg_color() -> Color:
	match _access_state:
		"dimmed":
			if winner_player != EMPTY:
				return Color(0.03, 0.05, 0.08, 0.58)
			return Color(0.02, 0.03, 0.05, 0.35)
		"frozen":
			return Color(0.03, 0.20, 0.31, 0.52)
		"targetable":
			return Color(0.05, 0.19, 0.09, 0.20)
		"ghost_target":
			return Color(0.13, 0.16, 0.06, 0.18)
		_:
			return Color(0.06, 0.07, 0.10, 0.08)


func _state_border_color() -> Color:
	match _feedback_kind:
		"active":
			return Color("#fff1a8")
		"freeze":
			return Color("#8af0ff")
		"attention":
			return Color("#fff1a8")
		"lightning":
			return Color("#fff16a")
		"spear":
			return Color("#ff7b32")
		"soul":
			return Color("#75ffad")
	if _active_highlighted:
		return Color("#f6c453")
	match _access_state:
		"dimmed":
			return Color(0.08, 0.10, 0.14, 0.65)
		"frozen":
			return Color("#70e7ff")
		"targetable":
			return Color("#6ee785")
		"ghost_target":
			return Color("#d9e774")
		_:
			return Color(0.18, 0.20, 0.26, 0.45)


func _sync_frozen_pulse() -> void:
	if _access_state == "frozen" and _feedback_kind.is_empty():
		if _frozen_pulse_tween != null and _frozen_pulse_tween.is_running():
			return
		if not is_inside_tree():
			return
		_frozen_pulse_tween = create_tween()
		_frozen_pulse_tween.set_loops()
		_frozen_pulse_tween.tween_property(self, "self_modulate", Color("#d9fbff"), 0.45)
		_frozen_pulse_tween.tween_property(self, "self_modulate", Color.WHITE, 0.45)
		return

	if _frozen_pulse_tween != null:
		_frozen_pulse_tween.kill()
		_frozen_pulse_tween = null
	self_modulate = Color.WHITE


func _player_label(player: int) -> String:
	match player:
		PLAYER1:
			return "X"
		PLAYER2:
			return "O"
		_:
			return ""


func _player_color(player: int) -> Color:
	match player:
		PLAYER1:
			return Color("#ff5a3d")
		PLAYER2:
			return Color("#4dd8ff")
		_:
			return Color("#f7f1de")
