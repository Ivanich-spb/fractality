class_name GameScreenLayoutBuilder
extends RefCounted

const MetaBoardScene := preload("res://scenes/game/meta_board.tscn")
const HUDScene := preload("res://scenes/ui/hud.tscn")
const PlayerPanelScene := preload("res://scenes/ui/player_panel.tscn")
const FinisherScene := preload("res://scenes/ui/finisher_scene.tscn")
const DrawScene := preload("res://scenes/ui/draw_scene.tscn")
const ResultOverlayScript := preload("res://scripts/ui/result_overlay.gd")
const CenterBannerScript := preload("res://scripts/ui/center_banner.gd")
const CatEyeBlinkScript := preload("res://scripts/ui/cat_eye_blink.gd")
const META_BOARD_BACKDROP := "res://assets/sprites/ui/meta_board_frame_v5b.png"
const META_BOARD_FRAME_SIZE := Vector2(466, 466)
# Per-side отступы под асимметричный grid hole ассета (морда сверху → top больше).
# Подобраны для ассета 1254x1254 при отображении 466x466 (scale ≈ 0.372).
const META_BOARD_CONTENT_MARGIN_LEFT := 66
const META_BOARD_CONTENT_MARGIN_TOP := 82
const META_BOARD_CONTENT_MARGIN_RIGHT := 66
const META_BOARD_CONTENT_MARGIN_BOTTOM := 64


static func build(owner: Control) -> Dictionary:
	owner.anchors_preset = Control.PRESET_FULL_RECT
	owner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 14)
	root_margin.add_theme_constant_override("margin_top", 10)
	root_margin.add_theme_constant_override("margin_right", 14)
	root_margin.add_theme_constant_override("margin_bottom", 10)
	owner.add_child(root_margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	root_margin.add_child(layout)

	var versus_row := HBoxContainer.new()
	versus_row.add_theme_constant_override("separation", 16)
	versus_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(versus_row)

	var player1_panel = PlayerPanelScene.instantiate()
	player1_panel.ability_requested.connect(Callable(owner, "enter_ability_targeting"))
	versus_row.add_child(player1_panel)

	var board_wrap := CenterContainer.new()
	board_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	versus_row.add_child(board_wrap)

	var field_frame := _make_meta_board_frame()
	board_wrap.add_child(field_frame)

	# Моргающие глаза кота в рамке (анимируются в сцене ничьей).
	var eye_blink = CatEyeBlinkScript.new()
	eye_blink.name = "CatEyeBlink"
	field_frame.add_child(eye_blink)

	var field_margin := MarginContainer.new()
	field_margin.name = "MetaBoardContent"
	field_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_margin.z_index = 10
	field_margin.add_theme_constant_override("margin_left", META_BOARD_CONTENT_MARGIN_LEFT)
	field_margin.add_theme_constant_override("margin_top", META_BOARD_CONTENT_MARGIN_TOP)
	field_margin.add_theme_constant_override("margin_right", META_BOARD_CONTENT_MARGIN_RIGHT)
	field_margin.add_theme_constant_override("margin_bottom", META_BOARD_CONTENT_MARGIN_BOTTOM)
	field_frame.add_child(field_margin)

	var meta_center := CenterContainer.new()
	meta_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_margin.add_child(meta_center)

	var meta_board = MetaBoardScene.instantiate()
	meta_board.cell_selected.connect(Callable(owner, "handle_cell_selected"))
	meta_center.add_child(meta_board)

	var player2_panel = PlayerPanelScene.instantiate()
	player2_panel.ability_requested.connect(Callable(owner, "enter_ability_targeting"))
	versus_row.add_child(player2_panel)

	var hud = HUDScene.instantiate()
	hud.restart_requested.connect(Callable(owner, "restart_game"))
	hud.menu_requested.connect(Callable(owner, "_on_menu_requested"))
	hud.ability_requested.connect(Callable(owner, "enter_ability_targeting"))
	hud.language_selected.connect(Callable(owner, "_on_language_selected"))
	layout.add_child(hud)

	var draw_scene = DrawScene.instantiate()
	draw_scene.hide_draw()
	owner.add_child(draw_scene)

	var finisher_scene = FinisherScene.instantiate()
	finisher_scene.finished.connect(Callable(owner, "_on_finisher_finished"))
	finisher_scene.hide_finisher()
	owner.add_child(finisher_scene)

	var center_banner = CenterBannerScript.new()
	owner.add_child(center_banner)

	var result_overlay = ResultOverlayScript.new()
	result_overlay.restart_requested.connect(Callable(owner, "restart_game"))
	result_overlay.menu_requested.connect(Callable(owner, "_on_menu_requested"))
	owner.add_child(result_overlay)

	var transition_dip := ColorRect.new()
	transition_dip.name = "TransitionDip"
	transition_dip.color = Color(0.0, 0.0, 0.0, 0.0)
	transition_dip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition_dip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_dip.z_index = 1000
	transition_dip.visible = false
	owner.add_child(transition_dip)

	return {
		"meta_board": meta_board,
		"hud": hud,
		"player1_panel": player1_panel,
		"player2_panel": player2_panel,
		"finisher_scene": finisher_scene,
		"draw_scene": draw_scene,
		"center_banner": center_banner,
		"result_overlay": result_overlay,
		"transition_dip": transition_dip,
		"eye_blink": eye_blink,
	}


static func _make_meta_board_frame() -> Control:
	var frame := Control.new()
	frame.name = "MetaBoardFrame"
	frame.custom_minimum_size = META_BOARD_FRAME_SIZE
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var backdrop := _make_meta_board_texture_layer(
		"MetaBoardBackdrop", META_BOARD_BACKDROP, 0)
	frame.add_child(backdrop)
	return frame


static func _make_meta_board_texture_layer(name: String, path: String, layer_z_index: int) -> Control:
	var texture := _load_texture(path)
	if texture != null:
		var layer := TextureRect.new()
		layer.name = name
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.texture = texture
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.z_index = layer_z_index
		return layer

	var fallback := ColorRect.new()
	fallback.name = name
	fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fallback.color = Color("#070a10")
	fallback.z_index = layer_z_index
	return fallback


static func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load(path) != OK:
		return null
	return ImageTexture.create_from_image(image)
