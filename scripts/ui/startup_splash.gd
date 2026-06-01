class_name StartupSplash
extends Control

## Короткая стартовая заставка перед главным меню.

const MainMenuScene := preload("res://scenes/ui/main_menu.tscn")
const GameScreenScene := preload("res://scenes/game/game_screen.tscn")
const FinisherDemoScript := preload("res://scripts/ui/finisher_demo.gd")
const MatchAudioBridgeScript := preload("res://scripts/ui/match_audio_bridge.gd")

const EMBLEM_PATH := "res://assets/sprites/branding/fractality_cat_emblem.png"
const WORDMARK_PATH := "res://assets/sprites/branding/fractality_wordmark.png"
const SKIP_DELAY := 1.0
const MUSIC_FADE_TIME := 7.8
const ANNOUNCER_TIME := 8.25
const MENU_TIME := 10.2

signal menu_opened(menu: Control)

var _audio = MatchAudioBridgeScript.new()
var _background: ColorRect
var _emblem: TextureRect
var _wordmark: TextureRect
var _fallback_title: Label
var _skip_button: Button
var _run_id: int = 0
var _finished: bool = false
var _opened_menu: Control
var _wordmark_final_y: float = 0.0
var _demo_override: String = ""
var _finisher_demo


func _ready() -> void:
	_ensure_layout()
	# Скрытый demo-режим записи finisher-GIF (?demo=finisher) — обычный flow не трогает.
	if _demo_request() == "finisher":
		_launch_finisher_demo()
		return
	_begin_sequence()


## Источник demo-флага: override (тест) → web query string → cmdline user args.
func _demo_request() -> String:
	if not _demo_override.is_empty():
		return _demo_override
	if OS.has_feature("web"):
		var search = JavaScriptBridge.eval("window.location.search", true)
		if typeof(search) == TYPE_STRING and "demo=finisher" in search:
			return "finisher"
	for arg: String in OS.get_cmdline_user_args():
		if "demo=finisher" in arg:
			return "finisher"
	return ""


func _launch_finisher_demo() -> void:
	_audio.stop_music(self)
	var screen: Control = GameScreenScene.instantiate()
	# Showcase-тайминги: короче win-beat, дольше виден finisher payoff.
	screen.win_beat_delay = 1.0
	screen.finisher_result_delay = 2.2
	add_child(screen)
	_finisher_demo = FinisherDemoScript.new()
	screen.add_child(_finisher_demo)
	_finisher_demo.start(screen)


func set_demo_override_for_test(value: String) -> void:
	_demo_override = value


func is_demo_running_for_test() -> bool:
	return _finisher_demo != null and is_instance_valid(_finisher_demo) and _finisher_demo.is_running()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_visuals()


func skip_for_test() -> Control:
	return _open_menu(_run_id)


func finish_for_test() -> Control:
	return _open_menu(_run_id)


func is_skip_visible_for_test() -> bool:
	_ensure_layout()
	return _skip_button.visible


func get_opened_menu_for_test() -> Control:
	return _opened_menu


func get_emblem_texture_path_for_test() -> String:
	return EMBLEM_PATH


func get_wordmark_texture_path_for_test() -> String:
	return WORDMARK_PATH


func _ensure_layout() -> void:
	if _background != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_background = ColorRect.new()
	_background.color = Color("#020305")
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)

	_emblem = TextureRect.new()
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.texture = load(EMBLEM_PATH) if ResourceLoader.exists(EMBLEM_PATH) else null
	_emblem.modulate = Color(1, 1, 1, 0)
	add_child(_emblem)

	_wordmark = TextureRect.new()
	_wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wordmark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wordmark.texture = load(WORDMARK_PATH) if ResourceLoader.exists(WORDMARK_PATH) else null
	_wordmark.modulate = Color(1, 1, 1, 0)
	add_child(_wordmark)

	_fallback_title = Label.new()
	_fallback_title.text = "FRACTALITY"
	_fallback_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fallback_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fallback_title.add_theme_font_size_override("font_size", 44)
	_fallback_title.add_theme_color_override("font_color", Color("#ff4a12"))
	_fallback_title.visible = _wordmark.texture == null
	add_child(_fallback_title)

	_skip_button = Button.new()
	_skip_button.text = tr("SPLASH_SKIP")
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.visible = false
	_skip_button.pressed.connect(_on_skip_pressed)
	add_child(_skip_button)

	_layout_visuals()


func _layout_visuals() -> void:
	if _background == null:
		return

	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		viewport_size = size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		viewport_size = Vector2(960, 540)

	var emblem_side := clampf(minf(viewport_size.x, viewport_size.y) * 0.48, 190.0, 330.0)
	_emblem.size = Vector2(emblem_side, emblem_side)
	_emblem.position = Vector2((viewport_size.x - emblem_side) * 0.5, viewport_size.y * 0.16)
	_emblem.pivot_offset = _emblem.size * 0.5

	var wordmark_width := minf(viewport_size.x * 0.76, 720.0)
	var wordmark_height := minf(viewport_size.y * 0.24, wordmark_width * 0.26)
	_wordmark.size = Vector2(wordmark_width, wordmark_height)
	_wordmark_final_y = viewport_size.y * 0.68
	_wordmark.position.x = (viewport_size.x - wordmark_width) * 0.5
	_wordmark.pivot_offset = _wordmark.size * 0.5

	_fallback_title.size = Vector2(wordmark_width, wordmark_height)
	_fallback_title.position = Vector2((viewport_size.x - wordmark_width) * 0.5, _wordmark_final_y)

	_skip_button.size = Vector2(104, 34)
	_skip_button.position = Vector2(viewport_size.x - _skip_button.size.x - 24, viewport_size.y - _skip_button.size.y - 20)


func _begin_sequence() -> void:
	_run_id += 1
	_finished = false
	var run_id := _run_id

	_audio.play_music(self, "splash_intro")
	_skip_button.visible = false
	_emblem.modulate.a = 0.0
	_emblem.scale = Vector2(0.85, 0.85)
	_wordmark.modulate.a = 0.0
	_wordmark.position.y = get_viewport_rect().size.y + 30.0
	_fallback_title.modulate.a = 0.0
	_fallback_title.position.y = get_viewport_rect().size.y + 30.0

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_emblem, "modulate:a", 1.0, 0.8).set_delay(0.2)
	tween.tween_property(_emblem, "scale", Vector2.ONE, 1.0).set_delay(0.2)
	tween.tween_property(_wordmark, "modulate:a", 1.0, 0.45).set_delay(2.0)
	tween.tween_property(_wordmark, "position:y", _wordmark_final_y, 0.65).set_delay(2.0)
	tween.tween_property(_fallback_title, "modulate:a", 1.0, 0.45).set_delay(2.0)
	tween.tween_property(_fallback_title, "position:y", _wordmark_final_y, 0.65).set_delay(2.0)

	_call_later(SKIP_DELAY, func() -> void:
		if _is_current(run_id):
			_skip_button.visible = true
	)
	_call_later(MUSIC_FADE_TIME, func() -> void:
		if _is_current(run_id):
			_audio.fade_out_music(self, 0.35)
	)
	_call_later(ANNOUNCER_TIME, func() -> void:
		if _is_current(run_id):
			_audio.play_announcer(self, "fractality_title")
	)
	_call_later(MENU_TIME, func() -> void:
		_open_menu(run_id)
	)


func _call_later(seconds: float, callback: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(callback)


func _is_current(run_id: int) -> bool:
	return run_id == _run_id and not _finished


func _on_skip_pressed() -> void:
	if _skip_button.visible:
		_open_menu(_run_id)


func _open_menu(run_id: int) -> Control:
	if not _is_current(run_id):
		return _opened_menu
	_finished = true
	_run_id += 1
	_audio.stop_music(self)
	_audio.stop_announcer(self)

	var menu: Control = MainMenuScene.instantiate()
	_opened_menu = menu
	var parent := get_parent()
	if parent != null:
		parent.add_child(menu)
		var tree := get_tree()
		if tree != null and parent == tree.root:
			tree.current_scene = menu
		queue_free()
	else:
		add_child(menu)
		hide()
	menu_opened.emit(menu)
	return menu
