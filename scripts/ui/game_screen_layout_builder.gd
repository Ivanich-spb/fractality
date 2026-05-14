class_name GameScreenLayoutBuilder
extends RefCounted

const MetaBoardScene := preload("res://scenes/game/meta_board.tscn")
const HUDScene := preload("res://scenes/ui/hud.tscn")
const PlayerPanelScene := preload("res://scenes/ui/player_panel.tscn")
const FinisherScene := preload("res://scenes/ui/finisher_scene.tscn")
const DrawScene := preload("res://scenes/ui/draw_scene.tscn")
const ResultOverlayScript := preload("res://scripts/ui/result_overlay.gd")
const CenterBannerScript := preload("res://scripts/ui/center_banner.gd")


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

	var meta_board = MetaBoardScene.instantiate()
	meta_board.cell_selected.connect(Callable(owner, "handle_cell_selected"))
	board_wrap.add_child(meta_board)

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

	return {
		"meta_board": meta_board,
		"hud": hud,
		"player1_panel": player1_panel,
		"player2_panel": player2_panel,
		"finisher_scene": finisher_scene,
		"draw_scene": draw_scene,
		"center_banner": center_banner,
		"result_overlay": result_overlay,
	}
