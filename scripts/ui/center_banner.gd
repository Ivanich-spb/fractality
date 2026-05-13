class_name CenterBanner
extends PanelContainer

var _label: Label
var _timer: Timer
var _key: String = ""
var _values: Dictionary = {}


func _ready() -> void:
	_ensure_layout()
	hide_banner()


func show_banner(key: String, values: Dictionary = {}, seconds: float = 3.0) -> void:
	_ensure_layout()
	_key = key
	_values = values.duplicate()
	refresh_text()
	visible = true
	_timer.stop()
	_timer.wait_time = seconds
	_timer.start()


func hide_banner() -> void:
	_ensure_layout()
	_timer.stop()
	visible = false
	_key = ""
	_values = {}


func refresh_text() -> void:
	_ensure_layout()
	if _key.is_empty():
		return
	_label.text = _format_translation(_key, _values)


func get_text_for_test() -> String:
	_ensure_layout()
	return "" if not visible else _label.text


func is_showing() -> bool:
	return visible


func _ensure_layout() -> void:
	if _label != null:
		return

	visible = false
	z_index = 80
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var overlay_style := StyleBoxFlat.new()
	overlay_style.bg_color = Color(0, 0, 0, 0)
	overlay_style.set_border_width_all(0)
	add_theme_stylebox_override("panel", overlay_style)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(330, 42)
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#061827f2")
	panel_style.border_color = Color("#70e7ff")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color("#e8fbff"))
	margin.add_child(_label)

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(hide_banner)
	add_child(_timer)


func _format_translation(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text
