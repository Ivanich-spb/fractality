extends "res://test/ui/ui_test_base.gd"

## UI smoke-тесты Phase 1.
## Проверяют контракт контроллеров без визуального pixel-perfect сравнения.
## Общая инфраструктура (загрузки, before_each/after_each, хелперы,
## FakeAIPlayer) вынесена в res://test/ui/ui_test_base.gd.


func test_cell_click_emits_board_and_cell_indices() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(2, 7)
	watch_signals(cell)

	var accepted: bool = cell.try_select()

	assert_true(accepted, "Пустая клетка принимает выбор")
	assert_signal_emitted_with_parameters(cell, "cell_selected", [2, 7])


func test_occupied_cell_blocks_click() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(0, 4)
	cell.set_cell_owner(PLAYER1, ScorpionCharacter)
	watch_signals(cell)

	var accepted: bool = cell.try_select()

	assert_false(accepted, "Занятая клетка не принимает повторный выбор")
	assert_signal_not_emitted(cell, "cell_selected")
	assert_true(cell.disabled, "Занятая клетка выключается для ввода")
	assert_eq(cell.get_mark_style_for_test(), "hook_flame",
		"Клетка рисует знак стилем персонажа")


func test_cell_renders_frost_mark_for_player2() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(0, 4)

	cell.set_cell_owner(PLAYER2, SubZeroCharacter)

	assert_eq(cell.get_mark_style_for_test(), "ice_mask",
		"Клетка рисует ледяной O через MarkView")
	assert_true(cell.has_sprite_mark_for_test(), "Клетка использует sprite strip для O")
	assert_eq(cell.get_mark_sprite_path_for_test(),
		"res://assets/sprites/marks/sub_zero/mark_cell_v5.png")


func test_sprite_strip_player_loads_strip_and_counts_frames() -> void:
	var strip: TextureRect = SpriteStripPlayer.new()
	_track_child(strip)

	var loaded: bool = strip.load_strip("res://assets/sprites/marks/scorpion/mark_cell.png",
		Vector2i(32, 32), 4, 8.0, false)

	assert_true(loaded, "SpriteStripPlayer загружает горизонтальный strip")
	assert_true(strip.is_using_strip())
	assert_eq(strip.get_frame_count_for_test(), 4)


func test_sprite_strip_player_falls_back_for_missing_strip() -> void:
	var strip: TextureRect = SpriteStripPlayer.new()
	_track_child(strip)

	var loaded: bool = strip.load_strip("res://assets/sprites/missing/nope.png",
		Vector2i(32, 32), 4, 8.0, false)

	assert_false(loaded, "Missing strip не считается загруженным")
	assert_false(strip.is_using_strip())


func test_board_active_highlight_can_be_toggled() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.set_active_highlight(true)
	assert_true(board.is_active_highlighted(), "Активная доска подсвечена")

	board.set_active_highlight(false)
	assert_false(board.is_active_highlighted(), "Неактивная доска без подсветки")

func test_board_access_state_can_be_toggled() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.set_access_state("targetable")
	assert_eq(board.get_access_state(), "targetable", "Ability target board получает отдельное состояние")

	board.set_access_state("dimmed")
	assert_eq(board.get_access_state(), "dimmed", "Недоступная доска приглушается")

	board.set_access_state("frozen")
	assert_eq(board.get_access_state(), "frozen", "Frozen board получает отдельное состояние")
	assert_true(board.has_frozen_overlay_for_test(),
		"Frozen board включает full-cover overlay asset")
	assert_eq(board.get_frozen_overlay_sprite_path_for_test(),
		"res://assets/sprites/effects/sub_zero_frozen_board_v5.png")

	board.set_access_state("normal")
	assert_false(board.has_frozen_overlay_for_test(),
		"Обычная доска скрывает frozen overlay")

	board.play_access_feedback("soul")
	assert_true(board.has_feedback_overlay_for_test(),
		"Soul Erase включает отдельный feedback overlay")
	assert_eq(board.get_feedback_overlay_sprite_path_for_test(),
		"res://assets/sprites/effects/shang_tsung_soul_erase_v2.png")


func test_frozen_board_overlay_keeps_marks_available() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.set_cell_owner(0, PLAYER2, SubZeroCharacter)
	board.set_access_state("frozen")

	assert_true(board.has_frozen_overlay_for_test())
	assert_true(board.get_cell(0).has_sprite_mark_for_test(),
		"Frozen overlay не должен очищать или заменять обычный mark")


func test_board_access_feedback_records_kind() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.play_access_feedback("freeze")

	assert_eq(board.get_last_feedback_kind(), "freeze", "Доска хранит последний feedback kind")


func test_board_soul_feedback_clears_after_duration() -> void:
	# Bug: для "soul"/"spear" play_access_feedback ставит _feedback_kind="soul"
	# и сразу возвращает без таймера cleanup'а — зелёный border висит "целый ход".
	# Контракт: после короткого таймаута feedback автоматически чистится.
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.play_access_feedback("soul")
	assert_eq(board.get_last_feedback_kind(), "soul")

	# Wait long enough for cleanup timer to fire (target ≤1 sec).
	await wait_seconds(1.1)

	assert_eq(board._feedback_kind, "",
		"После таймаута soul-feedback очищен (зелёный border убран)")


func test_board_spear_feedback_clears_after_duration() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.play_access_feedback("spear")
	assert_eq(board.get_last_feedback_kind(), "spear")
	await wait_seconds(1.1)

	assert_eq(board._feedback_kind, "",
		"После таймаута spear-feedback очищен")


func test_board_spear_target_overlay_is_held_until_cleared() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.set_spear_target(true)
	assert_true(board.has_feedback_overlay_for_test(),
		"Held spear-цепь показывает overlay")
	assert_eq(board.get_feedback_overlay_sprite_path_for_test(),
		"res://assets/sprites/effects/scorpion_spear_target_board.png")

	# Перерисовка доски (clear_access_feedback на каждом ходе) не гасит held-цепь.
	board.clear_access_feedback()
	assert_true(board.has_feedback_overlay_for_test(),
		"Held spear-цепь переживает clear_access_feedback")

	board.set_spear_target(false)
	assert_false(board.has_feedback_overlay_for_test(),
		"Снятие spear target убирает цепь")


func test_lightning_feedback_does_not_show_board_overlay_sprite() -> void:
	# Bug: спрайт-лента raiden_lightning_line_v1.png рисует молнию в центре
	# 128×128 кадра. Стретчится PRESET_FULL_RECT под доску → молния всегда
	# отображается в средней строке small board'а, даже если очищается
	# верхняя/нижняя. Cell-level feedback (yellow border + pulse) уже даёт
	# правильную row-индикацию, board-overlay сбивает с толку.
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.play_access_feedback("lightning")
	# Sprite-overlay не должен включаться для lightning — он rendered в центр
	# board'а независимо от реального ряда.
	assert_false(board.has_feedback_overlay_for_test(),
		"Lightning не должен показывать board-level sprite overlay (рисует не в той строке)")
	# Spear/Soul overlay'и остаются — они per-board, не row-specific.
	board.play_access_feedback("soul")
	assert_true(board.has_feedback_overlay_for_test(),
		"Soul board-overlay остаётся (per-board feedback)")


func test_lightning_feedback_covers_entire_global_row() -> void:
	# Bug: ability_system.last_affected_cells содержит только клетки, где БЫЛ
	# символ. Если в очищаемой строке стоит 1 крест — только 1 клетка получит
	# feedback вместо всех 9 клеток глобального ряда. Контракт фидбэк-слоя:
	# при `clear_horizontal_line` flash должен покрывать все 9 клеток ряда
	# на всех 3 малых досках.
	var GameScreenFeedback = load("res://scripts/ui/game_screen_feedback.gd")
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(2)

	# Берём верхний глобальный ряд: meta_row=0, local_row=0 → boards 0/1/2 × cells 0/1/2.
	# affected_cells как из ability_system: единственная клетка, в которой был символ.
	var affected = [Vector2i(0, 0)]
	GameScreenFeedback.on_ability_resolved(
		screen, PLAYER1, "clear_horizontal_line", 0, 0, affected)
	await wait_process_frames(1)

	# Все 9 клеток верхнего глобального ряда должны иметь lightning feedback.
	for board_col in 3:
		var board_idx = board_col  # meta_row=0, board_col=0..2
		var board = screen.meta_board.get_board(board_idx)
		for local_col in 3:
			var cell_idx = local_col  # local_row=0, local_col=0..2
			var cell = board.get_cell(cell_idx)
			assert_eq(cell.get_last_ability_feedback_kind_for_test(), "lightning",
				"Клетка (board=%d, cell=%d) в очищаемом ряду должна вспыхнуть lightning" \
					% [board_idx, cell_idx])
	# И все 3 малых доски в этом meta-row получили board-level feedback.
	for board_idx in [0, 1, 2]:
		var board = screen.meta_board.get_board(board_idx)
		assert_eq(board.get_last_feedback_kind(), "lightning",
			"Board %d в очищаемом ряду должна получить lightning feedback" % board_idx)


func test_lightning_cell_feedback_survives_board_refresh() -> void:
	# Bug: clear_horizontal_line вспыхивал на клетках, но следующий же _refresh_ui
	# вызывал set_cell_owner(EMPTY) на очищенных клетках, который сбрасывал
	# _ability_feedback_kind — молния гасла в том же кадре и была не видна.
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(0, 0)

	cell.play_ability_feedback("lightning")
	assert_eq(cell.get_active_ability_feedback_kind_for_test(), "lightning",
		"Lightning-вспышка активна сразу после каста")

	# Имитация перерисовки доски после очистки ряда: клетка стала пустой.
	cell.set_cell_owner(Cell.EMPTY)

	assert_eq(cell.get_active_ability_feedback_kind_for_test(), "lightning",
		"Lightning-вспышка переживает перерисовку очищенной клетки")


func test_cell_mark_feedback_records_played_state() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(0, 0)

	cell.play_mark_feedback()

	assert_true(cell.was_mark_feedback_played(), "Клетка хранит факт mark feedback")


func test_player_panel_shows_character_color_and_active_state() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)

	panel.set_character(ScorpionCharacter, "X")
	panel.set_active(true)

	assert_eq(panel.get_character_text(), "Scorched Paw")
	assert_eq(panel.get_symbol_text(), "X")
	assert_false(panel.is_symbol_visible_for_test(), "Символ X/O не занимает место в панели")
	assert_false(panel.is_role_label_visible_for_test(), "Role label скрыт в компактной панели")
	assert_true(panel.is_active_highlighted(), "Активный игрок подсвечен")
	assert_true(panel.get_accent_color().is_equal_approx(Color("#FF4500")),
		"Панель берёт цвет из CharacterData")

	panel.set_active(false)
	assert_false(panel.is_active_highlighted(), "Неактивная панель приглушается")


func test_player_panel_uses_animated_idle_sprite_from_character_data() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)

	panel.set_character(ScorpionCharacter, "X")

	assert_true(panel.has_animated_sprite(), "Панель загружает animated idle strip из sprite_refs")
	assert_eq(panel.get_sprite_state_key_for_test(), "idle")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/scorpion/idle.png")


func test_player_panel_switches_animated_sprite_by_state() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)
	panel.set_character(SubZeroCharacter, "O")

	panel.set_active(true)
	assert_eq(panel.get_sprite_state_key_for_test(), "active_turn")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/sub_zero/active_turn_v5.png")
	assert_eq(panel.get_active_sprite_fps_for_test(), 2.0,
		"PlayerPanel strips play slowly enough to read as animation, not flicker")

	panel.set_ability_state(true, true)
	assert_eq(panel.get_sprite_state_key_for_test(), "ability_start")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/sub_zero/ability_start_v5.png")

	panel.set_ability_state(true, false)
	panel.set_result_state(false, true)
	assert_eq(panel.get_sprite_state_key_for_test(), "lose_plain")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/sub_zero/lose_plain_v5.png")

	panel.set_draw_state(true)
	assert_eq(panel.get_sprite_state_key_for_test(), "draw")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/sub_zero/draw_milk_anim_v1.png")


func test_player_panel_uses_new_roster_sprite_and_ability_labels() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)

	panel.set_character(RaidenCharacter, "X")
	panel.set_ability_interactive(true)
	panel.set_ability_state(true, false)

	assert_eq(panel.get_character_text(), "Raithunder")
	assert_eq(panel.get_ability_button_text(), "Lightning")
	assert_eq(panel.get_ability_tooltip_text(),
		"Clear one horizontal row across the whole field.")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/raiden/idle_v1.png")

	panel.set_character(ShangTsungCharacter, "O")
	panel.set_ability_state(true, false)
	assert_eq(panel.get_character_text(), "Shawmancer")
	assert_eq(panel.get_ability_button_text(), "Soul Erase")
	assert_eq(panel.get_ability_tooltip_text(),
		"Erase one enemy mark on an open board.")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/shang_tsung/idle_v2.png")


func test_player_panel_falls_back_to_symbol_without_portrait() -> void:
	var character = CharacterData.new()
	character.display_name = "No Portrait"
	character.ability_id = "freeze_board"
	character.color = Color("#00BFFF")
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)

	panel.set_character(character, "O")

	assert_false(panel.has_portrait_texture(), "Без portrait панель остаётся на fallback-символе")
	assert_eq(panel.get_symbol_text(), "O")


func test_player_panel_updates_ability_state() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)
	panel.set_character(SubZeroCharacter, "O")

	panel.set_ability_interactive(true)
	panel.set_ability_state(true, false)
	assert_eq(panel.get_ability_state_text(), "Ready")
	assert_false(panel.is_state_label_visible_for_test(), "Ready/Used не показывается отдельной строкой")
	assert_eq(panel.get_ability_button_text(), "Freeze")
	assert_true(panel.is_ability_button_enabled(), "Ready ability получает кликабельную кнопку")
	assert_true(panel.get_ability_button_font_color_for_test().is_equal_approx(Color("#00BFFF")),
		"Ready ability показывается цветом персонажа")
	assert_eq(panel.get_ability_tooltip_text(), "Block one board for opponent's next move.")

	panel.set_ability_state(false, false)
	assert_eq(panel.get_ability_state_text(), "Used")
	assert_false(panel.is_ability_button_enabled(), "Used ability выключает кнопку")
	assert_true(panel.get_ability_button_font_color_for_test().is_equal_approx(Color("#6e7480")),
		"Used ability становится серой")

	panel.set_ability_state(true, true)
	assert_eq(panel.get_ability_state_text(), "Choose board")
	assert_false(panel.is_ability_button_enabled(), "Targeting выключает повторный клик")
	assert_true(panel.get_ability_button_font_color_for_test().is_equal_approx(Color("#00BFFF")),
		"Некликабельная, но не потраченная ability остаётся цветной")


func test_player_panel_ability_button_emits_request() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)
	panel.set_character(ScorpionCharacter, "X")
	panel.set_ability_interactive(true)
	panel.set_ability_state(true, false)
	watch_signals(panel)

	panel.request_ability_for_test()

	assert_signal_emitted(panel, "ability_requested")


func test_player_panel_clear_finisher_keeps_container_position() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)
	panel.set_character(ScorpionCharacter, "X")
	panel.position = Vector2(120.0, 32.0)

	panel.set_finisher_state("loser", "spear")
	panel.clear_finisher_state()

	assert_eq(panel.position, Vector2(120.0, 32.0),
		"PlayerPanel не должен вручную сбрасывать position внутри HBoxContainer")
	assert_eq(panel.rotation, 0.0)
	assert_eq(panel.scale, Vector2.ONE)


func test_player_panel_shows_finisher_victim_state() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)
	panel.set_character(SubZeroCharacter, "O")

	panel.set_finisher_state("loser", "freeze")

	assert_true(panel.is_fractality_victim(), "Проигравшая панель получает состояние жертвы finisher")
	assert_eq(panel.get_finisher_state_text(), "Frozen slip")

	panel.set_character(RaidenCharacter, "X")
	panel.set_finisher_state("loser", "soul")
	assert_eq(panel.get_finisher_state_text(), "Soul drained")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/raiden/status_soul_drained_v1.png",
		"Shawmancer Fractality должен показывать victim-state соперника, а не боевую стойку")

	panel.set_finisher_state("loser", "lightning")
	assert_eq(panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/raiden/status_shocked_v1.png")


func test_finisher_scene_uses_freeze_payoff_for_sub_zero() -> void:
	var scene: Control = FinisherScene.new()
	_track_child(scene)

	scene.play_finisher(SubZeroCharacter, ScorpionCharacter, "left")

	assert_true(scene.is_playing(), "FinisherScene показывает payoff-сценку")
	assert_eq(scene.get_payoff_kind(), "freeze", "Sub-Zero запускает ледяной payoff")
	assert_eq(scene.get_loser_side(), "left", "Сценка знает сторону проигравшего")
	assert_eq(scene.get_status_text(), "Ice rink!")
	assert_eq(scene.get_banner_text(), "FRACTALITY!", "Финишер показывает крупный баннер FRACTALITY")
	assert_false(scene.has_character_cards(), "Финишер не дублирует бойцов карточками — расправа в панелях")


func test_finisher_scene_uses_spear_payoff_for_scorpion() -> void:
	var scene: Control = FinisherScene.new()
	_track_child(scene)

	scene.play_finisher(ScorpionCharacter, SubZeroCharacter, "right")

	assert_eq(scene.get_payoff_kind(), "spear", "Scorpion запускает hook/ember payoff")
	assert_eq(scene.get_status_text(), "Hook pull!")
	assert_eq(scene.get_banner_text(), "FRACTALITY!")
	assert_false(scene.has_character_cards())


func test_finisher_scene_styled_like_draw_scene_for_consistency() -> void:
	# Bug: FinisherScene рисовал «коробку-плашку» (boxed banner с border'ом
	# и тёмным фоном 0.55 alpha), которая выглядела чужеродно. DrawScene
	# использует лёгкую виньетку (alpha 0.30) + крупные текст-метки с
	# чёрным outline'ом. Делаем то же для финишера для консистентности.
	var scene: Control = FinisherScene.new()
	_track_child(scene)
	scene.play_finisher(SubZeroCharacter, ScorpionCharacter, "left")
	await wait_process_frames(1)

	assert_eq(scene.get_title_outline_size_for_test(), 6,
		"Title должен иметь outline 6px как в DrawScene")
	assert_false(scene.has_banner_panel_for_test(),
		"Боксированный banner-panel убран — текст просто по центру виньетки")


func test_finisher_scene_uses_distinct_roster_payoff_kinds() -> void:
	var scene: Control = FinisherScene.new()
	_track_child(scene)

	scene.play_finisher(RaidenCharacter, ShangTsungCharacter, "right")
	assert_eq(scene.get_payoff_kind(), "lightning")
	assert_eq(scene.get_status_text(), "Nine-volt storm!")

	scene.play_finisher(ShangTsungCharacter, RaidenCharacter, "left")
	assert_eq(scene.get_payoff_kind(), "soul")
	assert_eq(scene.get_status_text(), "Nine lives tax!")


func test_cat_eye_blink_start_and_stop() -> void:
	var blink: Control = CatEyeBlink.new()
	_track_child(blink)
	await wait_process_frames(1)

	assert_false(blink.is_blinking_for_test(), "По умолчанию глаза не моргают")
	blink.start_blinking()
	assert_true(blink.is_blinking_for_test(), "start_blinking активирует моргание")
	blink.stop_blinking()
	assert_false(blink.is_blinking_for_test(), "stop_blinking гасит моргание")


func test_draw_scene_shows_comic_relief_state() -> void:
	var scene: Control = DrawScene.new()
	_track_child(scene)

	scene.show_draw(ScorpionCharacter, SubZeroCharacter)

	assert_true(scene.is_showing(), "DrawScene включается при ничьей")
	assert_eq(scene.get_title_text(), "Draw!")
	assert_eq(scene.get_status_text(), "Milk break")


func test_won_board_marks_winner() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(1)

	board.mark_winner(PLAYER2, SubZeroCharacter)

	assert_eq(board.winner_player, PLAYER2, "Доска хранит победителя")
	assert_false(board.has_winner_badge(), "Маленький winner badge скрыт и не двигает grid")
	assert_true(board.has_winner_overlay(), "Победитель виден большим знаком поверх доски")
	assert_eq(board.get_winner_overlay_style(), "ice_mask",
		"Большой знак победителя берёт стиль персонажа")
	assert_true(board.has_winner_sprite_mark(), "Закрытая доска использует sprite claim mark")
	assert_eq(board.get_winner_sprite_path_for_test(),
		"res://assets/sprites/marks/sub_zero/mark_board_claim_v5.png")
	assert_eq(board.get_winner_sprite_fps_for_test(), 2.0,
		"Большой claim mark должен пульсировать медленно, без частого мигания")


func test_game_screen_cell_click_makes_move() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	assert_true(screen.player1_panel.is_active_highlighted(), "До первого хода активен левый игрок")
	assert_eq(screen.player1_panel.get_ability_button_text(), "Spear")
	assert_eq(screen.hud.get_ability_button_text(), "", "Нижний HUD больше не дублирует ability")
	assert_false(screen.hud.has_ability_button_for_test(), "Ability-кнопка живёт только в PlayerPanel")
	assert_true(screen.player1_panel.is_ability_button_enabled(),
		"Активный игрок может нажать ability в боковой панели")
	assert_false(screen.player2_panel.is_ability_button_enabled(),
		"Неактивная панель не кликабельна")

	var accepted: bool = screen.handle_cell_selected(0, 0)

	assert_true(accepted, "GameScreen прокидывает клик в GameState")
	assert_eq(screen.game_state.board.small_boards[0][0], PLAYER1, "Клетка занята игроком 1")
	assert_true(screen.meta_board.get_board(0).get_cell(0).was_mark_feedback_played(),
		"Последний поставленный знак получает mark feedback")
	assert_eq(screen.meta_board.get_board(0).get_last_feedback_kind(), "active",
		"Следующая активная доска получает active feedback")
	assert_eq(_audio_manager().last_key, "mark_place", "Ход запрашивает звук постановки знака")
	assert_eq(screen.game_state.current_player, PLAYER2, "После хода очередь переходит к игроку 2")
	assert_true(screen.player2_panel.is_active_highlighted(), "После хода активна правая панель")
	assert_true(screen.player2_panel.is_ability_button_enabled(),
		"PVP второй игрок может активировать ability из своей панели")
	assert_false(screen.player1_panel.is_active_highlighted(), "Левая панель после хода приглушена")


func test_game_screen_pvp_does_not_make_auto_ai_move() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(2)

	screen.handle_cell_selected(0, 0)
	await wait_process_frames(3)

	assert_eq(screen.game_state.current_player, PLAYER2, "PVP после хода ждёт второго игрока")
	assert_eq(_count_marks(screen.game_state.board, PLAYER2), 0, "PVP не делает автоход за O")


func test_game_screen_pve_makes_one_ai_move_after_player_move() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	_track_child(screen)
	await wait_process_frames(2)

	screen.handle_cell_selected(0, 0)
	assert_true(screen.player2_panel.is_active_highlighted(), "Во время AI-turn активна правая панель")
	assert_true(screen.player2_panel.is_ai_controlled(), "PVE помечает правую панель как AI")
	assert_false(screen.player2_panel.is_ability_button_enabled(),
		"AI-панель не даёт человеку нажать Freeze")
	assert_eq(_count_marks(screen.game_state.board, PLAYER2), 0,
		"AI не ходит мгновенно в тот же frame")
	await wait_seconds(0.55)

	assert_eq(screen.game_state.current_player, PLAYER1, "PVE после AI хода возвращает очередь игроку")
	assert_eq(_count_marks(screen.game_state.board, PLAYER1), 1, "Игрок сделал один ход")
	assert_eq(_count_marks(screen.game_state.board, PLAYER2), 1, "AI сделал один обычный ход")
	assert_true(screen.player1_panel.is_active_highlighted(), "После AI хода снова активен левый игрок")


func test_game_screen_blocks_human_click_while_ai_is_thinking() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	_track_child(screen)
	await wait_process_frames(2)

	screen.force_ai_turn_for_test()
	var accepted: bool = screen.handle_cell_selected(0, 0)

	assert_false(accepted, "Клик игрока во время AI-turn отклоняется")
	assert_eq(screen.hud.get_status_text(), "AI thinking")


func test_hud_menu_button_emits_menu_requested() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	watch_signals(screen)

	screen.hud.request_menu_for_test()

	assert_signal_emitted(screen, "menu_requested")
	assert_true(screen.hud.has_bottom_action_bar(), "Menu/Restart живут в нижней action bar")


func test_main_menu_returns_from_pvp_and_starts_pve() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	var pvp_screen = menu.start_pvp_for_test()
	await wait_process_frames(2)
	pvp_screen.hud.request_menu_for_test()
	await wait_process_frames(2)

	menu.select_ai_difficulty_for_test(AIPlayer.Difficulty.HARD)
	var pve_screen = menu.start_pve_for_test()
	await wait_process_frames(2)

	assert_eq(pve_screen.game_state.mode, GameState.Mode.PVE, "После возврата меню запускает VS AI")
	assert_eq(menu.get_selected_ai_difficulty_for_test(), AIPlayer.Difficulty.HARD,
		"Возврат в меню сохраняет выбранную сложность")
	assert_eq(pve_screen.ai_difficulty, AIPlayer.Difficulty.HARD,
		"Новая PVE-партия получает сохранённую сложность")


func test_main_menu_character_selectors_pass_selected_roster_to_game_screen() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_eq(menu.get_selected_player1_character_id_for_test(), "scorpion")
	assert_eq(menu.get_selected_player2_character_id_for_test(), "sub_zero")

	menu.select_next_player1_character_for_test()
	menu.select_next_player2_character_for_test()
	var screen = menu.start_pve_for_test()
	await wait_process_frames(2)

	assert_eq(menu.get_selected_player1_character_id_for_test(), "raiden")
	assert_eq(menu.get_selected_player2_character_id_for_test(), "shang_tsung")
	assert_eq(screen.game_state.get_character_for_player(PLAYER1).display_name, "Raithunder")
	assert_eq(screen.game_state.get_character_for_player(PLAYER2).display_name, "Shawmancer")
	assert_eq(screen.player1_panel.get_ability_button_text(), "Lightning")
	assert_eq(screen.player2_panel.get_ability_button_text(), "Soul Erase")


func test_game_screen_pve_restart_keeps_pve_mode() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen.initial_ai_difficulty = AIPlayer.Difficulty.EXTRA_HARD
	screen._ai_player = FakeAIPlayer.new()
	_track_child(screen)
	await wait_process_frames(2)
	screen.handle_cell_selected(0, 0)
	await wait_seconds(0.55)

	screen.restart_game()

	assert_eq(screen.game_state.mode, GameState.Mode.PVE, "Restart сохраняет режим PVE")
	assert_eq(screen.ai_difficulty, AIPlayer.Difficulty.EXTRA_HARD, "Restart сохраняет выбранную сложность")
	assert_eq(screen.game_state.current_player, PLAYER1, "Restart начинает с игрока")
	assert_eq(_count_marks(screen.game_state.board, PLAYER2), 0, "Restart очищает AI-ходы")
	assert_true(screen.player1_panel.is_active_highlighted(), "Restart возвращает подсветку на левую панель")
	assert_true(screen.game_state.ability_system.can_use_ability(PLAYER2),
		"Restart возвращает Freeze AI")


func test_game_screen_pve_uses_selected_ai_difficulty() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen.initial_ai_difficulty = AIPlayer.Difficulty.HARD
	var fake_ai := FakeAIPlayer.new()
	screen._ai_player = fake_ai
	_track_child(screen)
	await wait_process_frames(2)

	screen.handle_cell_selected(0, 0)
	await wait_seconds(0.55)

	assert_eq(fake_ai.last_difficulty, AIPlayer.Difficulty.HARD,
		"PVE передаёт выбранную сложность в AIPlayer")


func test_game_screen_pve_ai_does_not_use_freeze_without_tactical_threat() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	_track_child(screen)
	await wait_process_frames(2)
	watch_signals(screen.game_state)

	screen.handle_cell_selected(0, 0)
	await wait_seconds(0.55)

	assert_signal_not_emitted(screen.game_state, "ability_used")
	assert_true(screen.game_state.ability_system.can_use_ability(PLAYER2),
		"PVE AI не тратит Freeze без немедленной угрозы")


func test_game_screen_pve_ai_uses_freeze_on_tactical_threat() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	var fake_ai := FakeAIPlayer.new()
	screen._ai_player = fake_ai
	_track_child(screen)
	await wait_process_frames(2)
	watch_signals(screen.game_state)
	screen.game_state.board.small_boards[1][0] = PLAYER1
	screen.game_state.board.small_boards[1][1] = PLAYER1

	screen.handle_cell_selected(0, 0)
	await wait_seconds(0.55)

	assert_signal_emitted(screen.game_state, "ability_used")
	assert_signal_emitted_with_parameters(screen.game_state, "active_board_released",
		["frozen_board", 1, PLAYER1])
	assert_eq(screen.game_state.active_board, FREE_CHOICE,
		"Тактический Freeze доски назначения даёт игроку свободный выбор")
	var frozen: Array = screen.game_state.ability_system.get_frozen_boards()
	assert_eq(frozen.size(), 1, "AI оставляет одну замороженную доску")
	assert_eq(frozen[0], 1, "AI Freeze выбирает доску с немедленной угрозой")
	assert_true(screen.game_state.is_board_frozen_for_player(PLAYER1, frozen[0]),
		"Замороженная доска остаётся запрещённой")
	assert_false(screen.game_state.is_board_frozen_for_player(PLAYER2, frozen[0]),
		"Freeze блокирует только следующий ход соперника")
	assert_eq(screen.meta_board.get_board(frozen[0]).get_last_feedback_kind(), "freeze")
	assert_eq(screen.meta_board.get_board(frozen[0]).get_access_state(), "frozen")
	assert_eq(screen.hud.get_status_text(), "Sub-Furro froze board 2. Choose any other board")
	assert_eq(screen.get_center_banner_text_for_test(), "Sub-Furro froze board 2 for your next move")
	assert_true(screen.is_center_banner_visible_for_test(),
		"Freeze показывает заметный центральный banner")

	screen.hud.select_language("ru")
	await wait_process_frames(1)

	assert_eq(screen.get_center_banner_text_for_test(), "Sub-Furro заморозил доску 2 на твой ход",
		"Центральный Freeze banner локализуется без restart")


func test_game_screen_pve_ai_does_not_use_freeze_twice() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	_track_child(screen)
	await wait_process_frames(2)

	screen.handle_cell_selected(0, 0)
	await wait_seconds(0.55)
	var frozen_after_first: Array = screen.game_state.ability_system.get_frozen_boards()
	var next_move := _first_available_human_move(screen.game_state.board, frozen_after_first)

	screen.handle_cell_selected(next_move.x, next_move.y)
	await wait_seconds(0.55)

	assert_true(screen.game_state.ability_system.can_use_ability(PLAYER2),
		"Без угрозы AI всё ещё не тратит Freeze")
	assert_false(screen.game_state.ability_system.used_abilities.get(PLAYER2, false),
		"AI не помечает Freeze used без тактического использования")


func test_game_screen_pve_shawmancer_erases_player_threat() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen.initial_player2_character = ShangTsungCharacter
	var fake_ai := FakeAIPlayer.new()
	screen._ai_player = fake_ai
	_track_child(screen)
	await wait_process_frames(2)
	screen.game_state.board.small_boards[1][0] = PLAYER1
	screen.game_state.board.small_boards[1][1] = PLAYER1

	screen.handle_cell_selected(0, 0)
	await wait_seconds(0.55)

	assert_eq(screen.game_state.board.small_boards[1][0], 0,
		"Shawmancer стирает один символ из немедленной угрозы игрока")
	assert_false(screen.game_state.ability_system.can_use_ability(PLAYER2),
		"AI тратит Soul Erase только после применения")


func test_game_screen_restart_resets_match() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.handle_cell_selected(0, 0)
	screen.handle_cell_selected(0, 0)

	screen.restart_game()

	assert_eq(screen.game_state.current_player, PLAYER1, "Restart возвращает ход игроку 1")
	assert_eq(screen.game_state.board.small_boards[0][0], 0, "Restart очищает клетки")
	assert_true(screen.game_state.game_active, "После restart партия сразу активна")
	assert_eq(screen.hud.get_status_text(), "Place a mark", "Restart возвращает стартовый hint")


func test_game_screen_result_overlay_restart_starts_clean_match() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.win_beat_delay = 0.0
	screen.plain_win_delay = 0.0
	screen._on_game_won(PLAYER1)
	screen.finish_fractality_timeout_for_test()
	await wait_seconds(0.05)
	assert_true(screen.is_result_overlay_visible_for_test(), "Перед restart result overlay видим")

	screen.result_overlay.request_restart_for_test()
	await wait_process_frames(1)

	assert_false(screen.is_result_overlay_visible_for_test(), "Restart скрывает result overlay")
	assert_false(screen.is_fractality_active(), "Restart чистит Fractality state")
	assert_false(screen.meta_board.has_fractality_mode_for_test(),
		"Restart возвращает MetaBoard в обычный visual mode")
	assert_false(screen.is_finisher_playing(), "Restart чистит finisher state")
	assert_true(screen.game_state.game_active, "Restart сразу запускает новую партию")
	assert_eq(screen.game_state.current_player, PLAYER1)
	assert_eq(screen.game_state.board.small_boards[0][0], 0)
	assert_eq(screen.hud.get_status_text(), "Place a mark")


func test_game_screen_restart_ignores_stale_ai_move() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.handle_cell_selected(0, 0)
	screen.restart_game()
	await wait_seconds(0.45)

	assert_eq(_count_marks(screen.game_state.board, PLAYER2), 0,
		"AI callback из старой партии не ставит O после restart")
	assert_true(screen.game_state.game_active)
	assert_eq(screen.game_state.current_player, PLAYER1)


func test_game_screen_invalid_move_updates_hud_hint() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.handle_cell_selected(0, 0)
	var accepted: bool = screen.handle_cell_selected(5, 0)

	assert_false(accepted, "Wrong board отклоняется")
	assert_eq(screen.hud.get_status_text(), "Board 1 only")
	assert_eq(_audio_manager().last_key, "invalid", "Невалидный клик запрашивает UI invalid sound")
	assert_eq(screen.game_state.current_player, PLAYER2, "Невалидный клик не меняет ход")


func test_first_match_onboarding_shows_action_hints() -> void:
	FirstMatchOnboarding.set_seen_for_test(false)
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	assert_eq(screen.hud.get_status_text(), "You can play anywhere")
	assert_eq(screen.meta_board.get_board(4).get_access_state(), "normal")
	assert_true(screen.meta_board.get_board(4).is_active_highlighted())

	screen.handle_cell_selected(0, 0)

	assert_eq(screen.hud.get_status_text(), "Opponent must play board 1")
	assert_eq(screen.meta_board.get_board(0).get_access_state(), "targetable")


func test_first_match_wrong_board_flashes_active_board() -> void:
	FirstMatchOnboarding.set_seen_for_test(false)
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.handle_cell_selected(0, 0)
	var accepted: bool = screen.handle_cell_selected(5, 0)

	assert_false(accepted)
	assert_eq(screen.hud.get_status_text(), "Board 1 is active")
	assert_eq(screen.meta_board.get_board(0).get_last_feedback_kind(), "attention")


func test_first_match_ability_targeting_uses_ghost_state() -> void:
	FirstMatchOnboarding.set_seen_for_test(false)
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.enter_ability_targeting()

	assert_eq(screen.hud.get_status_text(), "Choose a board to target")
	assert_eq(screen.meta_board.get_board(4).get_access_state(), "ghost_target")


func test_game_screen_ability_mode_targets_board_without_making_move() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.player1_panel.request_ability_for_test()
	assert_true(screen.is_ability_targeting(), "Кнопка ability в панели включает targeting")
	assert_eq(_audio_manager().last_key, "click", "Ability button запрашивает UI click sound")
	var accepted: bool = screen.handle_cell_selected(4, 7)

	assert_true(accepted, "Клик в ability mode применяет способность")
	assert_eq(screen.game_state.board.small_boards[4][7], 0,
		"Ability targeting не ставит символ в клетку")
	assert_eq(screen.game_state.current_player, PLAYER1,
		"После выбора цели ability игрок всё ещё делает обычный ход")
	assert_false(screen.is_ability_targeting(), "После успешного выбора цель ability mode выключается")
	assert_eq(screen.hud.get_status_text(), "Spear set board 5")
	assert_eq(screen.hud.get_ability_status_text(), "Spear set board 5")
	assert_eq(screen.meta_board.get_board(4).get_last_feedback_kind(), "spear")
	assert_true(screen.meta_board.get_board(4).has_feedback_overlay_for_test(),
		"Spear target overlay остаётся видимым после выбора цели")
	await wait_seconds(0.55)
	assert_true(screen.meta_board.get_board(4).has_feedback_overlay_for_test(),
		"Spear target overlay не должен быть короткой вспышкой")

	assert_true(screen.handle_cell_selected(0, 0), "После выбора Spear игрок делает обычный ход")
	await wait_process_frames(1)
	assert_true(screen.meta_board.get_board(4).has_feedback_overlay_for_test(),
		"Цепь держится после хода кастера — соперник ещё не сходил на перенаправленную доску")

	# Redirect форсит соперника на board 4; именно его ход завершает действие цепи.
	assert_true(screen.handle_cell_selected(4, 0), "Соперник ходит на перенаправленную доску")
	await wait_process_frames(1)
	assert_false(screen.meta_board.get_board(4).has_feedback_overlay_for_test(),
		"После хода соперника цепь снимается — действие суперсилы завершено")


func test_game_screen_lightning_ability_clears_selected_global_row() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_player1_character = RaidenCharacter
	_track_child(screen)
	await wait_process_frames(1)
	screen.game_state.board.small_boards[3][3] = PLAYER1
	screen.game_state.board.small_boards[4][4] = PLAYER2
	screen.game_state.board.small_boards[5][5] = PLAYER1
	screen.refresh_for_test()

	screen.player1_panel.request_ability_for_test()
	assert_eq(screen.hud.get_status_text(), "Lightning: choose a cell in the row to clear")
	assert_eq(screen.meta_board.get_board(4).get_access_state(), "normal",
		"Lightning подсвечивает не всю доску, а линии внутри неё")
	assert_eq(screen.meta_board.get_board(4).get_ability_target_kind_for_test(), "line")
	assert_eq(screen.meta_board.get_board(4).get_ability_target_cells_for_test(), [3, 4, 5])
	assert_eq(screen.meta_board.get_board(4).get_visible_line_target_rows_for_test(), [1])
	assert_eq(screen.meta_board.get_board(4).get_cell(1).get_ability_target_kind_for_test(), "")
	assert_eq(screen.meta_board.get_board(4).get_cell(4).get_ability_target_kind_for_test(), "line")

	assert_false(screen.handle_cell_selected(4, 1),
		"Пустой/неподсвеченный глобальный ряд не тратит Lightning")
	assert_true(screen.is_ability_targeting())
	assert_true(screen.game_state.can_current_player_use_ability())

	var accepted: bool = screen.handle_cell_selected(4, 4)

	assert_true(accepted)
	assert_eq(screen.game_state.board.small_boards[3][3], 0)
	assert_eq(screen.game_state.board.small_boards[4][4], 0)
	assert_eq(screen.game_state.board.small_boards[5][5], 0)
	assert_eq(screen.meta_board.get_board(3).get_last_feedback_kind(), "lightning")
	assert_eq(screen.meta_board.get_board(4).get_cell(4).get_last_ability_feedback_kind_for_test(), "lightning")
	assert_eq(screen.hud.get_status_text(), "Lightning: row cleared")


func test_game_screen_soul_erase_targets_occupied_cell() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_player2_character = ShangTsungCharacter
	_track_child(screen)
	await wait_process_frames(1)
	screen.handle_cell_selected(0, 0)
	screen.game_state.board.small_boards[0][4] = PLAYER2
	screen.refresh_for_test()

	screen.player2_panel.request_ability_for_test()
	assert_eq(screen.hud.get_status_text(), "Soul Erase: choose an enemy mark")
	assert_eq(screen.meta_board.get_board(0).get_cell(0).get_ability_target_kind_for_test(), "erase")
	assert_eq(screen.meta_board.get_board(0).get_cell(1).get_ability_target_kind_for_test(), "")
	assert_eq(screen.meta_board.get_board(0).get_cell(4).get_ability_target_kind_for_test(), "",
		"Soul Erase не подсвечивает свои символы")
	var accepted: bool = screen.handle_cell_selected(0, 0)

	assert_true(accepted)
	assert_eq(screen.game_state.board.small_boards[0][0], 0)
	assert_eq(screen.meta_board.get_board(0).get_last_feedback_kind(), "soul")
	assert_eq(screen.meta_board.get_board(0).get_cell(0).get_last_ability_feedback_kind_for_test(), "soul")
	assert_eq(screen.hud.get_status_text(), "Soul Erase: mark erased")


func test_game_screen_cell_targeting_skips_closed_board() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_player1_character = RaidenCharacter
	_track_child(screen)
	await wait_process_frames(1)
	screen.game_state.board.board_winners[2] = PLAYER1
	screen.refresh_for_test()

	screen.player1_panel.request_ability_for_test()

	assert_eq(screen.meta_board.get_board(2).get_access_state(), "dimmed")
	assert_eq(screen.meta_board.get_board(2).get_ability_target_cells_for_test().size(), 0)


func test_game_screen_ability_targeting_marks_all_available_boards() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	assert_eq(screen.hud.get_ability_button_text(), "")
	assert_eq(screen.hud.get_ability_tooltip_text(), "")
	assert_false(screen.hud.has_ability_button_for_test())
	assert_eq(screen.player1_panel.get_ability_button_text(), "Spear")
	assert_eq(screen.player1_panel.get_ability_tooltip_text(),
		"Choose a board. After your move opponent must play there.")
	screen.player1_panel.request_ability_for_test()

	assert_eq(screen.meta_board.get_board(4).get_access_state(), "targetable")
	assert_eq(screen.hud.get_status_text(),
		"Spear: choose board. After your move opponent goes there")


func test_game_screen_ability_targeting_keeps_player_panels_in_layout() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(2)
	var left_position: Vector2 = screen.player1_panel.position
	var right_position: Vector2 = screen.player2_panel.position

	screen.player1_panel.request_ability_for_test()
	await wait_process_frames(1)

	assert_true(screen.is_ability_targeting())
	assert_eq(screen.player1_panel.position, left_position,
		"Ability targeting не должен сдвигать левую player panel")
	assert_eq(screen.player2_panel.position, right_position,
		"Ability targeting не должен класть правую panel поверх левой")


func test_game_screen_marks_forced_unavailable_boards_as_dimmed() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.handle_cell_selected(0, 0)

	assert_eq(screen.meta_board.get_board(0).get_access_state(), "normal")
	assert_eq(screen.meta_board.get_board(1).get_access_state(), "dimmed")

func test_game_screen_marks_current_players_frozen_board() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.game_state.board.current_player = PLAYER2
	screen.game_state.use_ability(3)
	screen.game_state.board.current_player = PLAYER1
	screen.game_state.board.active_board = FREE_CHOICE

	screen.refresh_for_test()

	assert_eq(screen.meta_board.get_board(3).get_access_state(), "frozen")
	assert_true(screen.meta_board.get_board(3).has_frozen_overlay_for_test())
	assert_false(screen.meta_board.get_board(3).is_active_highlighted(),
		"Frozen state приоритетнее жёлтой active/free-choice подсветки")


func test_game_screen_plays_ability_activation_sound() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.game_state.board.current_player = PLAYER2
	screen.game_state.use_ability(3)

	assert_eq(_audio_manager().last_scope, "character",
		"Активация способности — character-scoped звук")
	assert_eq(_audio_manager().last_key, "ability_start",
		"Активация способности проигрывает ability_start")


func test_game_screen_highlights_all_available_boards_on_free_choice() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.game_state.board.active_board = FREE_CHOICE
	screen.game_state.board.board_winners[8] = PLAYER1
	screen.game_state.board.current_player = PLAYER2
	screen.game_state.use_ability(3)
	screen.game_state.board.current_player = PLAYER1

	screen.refresh_for_test()

	assert_true(screen.meta_board.get_board(0).is_active_highlighted(),
		"При свободном выборе доступные доски подсвечиваются жёлтым")
	assert_false(screen.meta_board.get_board(3).is_active_highlighted(),
		"Frozen-доска не получает active/free-choice подсветку")
	assert_false(screen.meta_board.get_board(8).is_active_highlighted(),
		"Закрытая доска не подсвечивается как доступная")


func test_game_screen_uses_meta_board_frame_asset() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	var frame := screen.find_child("MetaBoardFrame", true, false)
	assert_not_null(frame,
		"GameScreen оборачивает MetaBoard в asset frame")
	var backdrop := screen.find_child("MetaBoardBackdrop", true, false)
	assert_not_null(backdrop,
		"GameScreen рисует field backdrop как единый asset frame ниже MetaBoard")
	assert_eq(backdrop.mouse_filter, Control.MOUSE_FILTER_IGNORE,
		"Field backdrop не должен перекрывать клики по MetaBoard")
	assert_gt(screen.finisher_scene.z_index, screen.meta_board.get_board(0).find_child("WinnerOverlay", true, false).z_index,
		"FinisherScene должен быть выше доски, чтобы payoff не проваливался под board marks")
	assert_gt(screen.result_overlay.z_index, screen.meta_board.get_board(0).find_child("WinnerOverlay", true, false).z_index,
		"Result overlay должен быть выше крупных board-claim marks")


func test_game_screen_frozen_board_rejects_while_pending_and_flashes() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.game_state.board.current_player = PLAYER2
	screen.game_state.use_ability(3)
	screen.game_state.board.active_board = FREE_CHOICE

	screen.game_state.board.current_player = PLAYER1
	assert_false(screen.handle_cell_selected(3, 0), "Freeze блокирует игрока")
	assert_eq(screen.hud.get_status_text(), "Board is frozen")
	assert_eq(screen.get_center_banner_text_for_test(), "Board is frozen")
	assert_eq(screen.meta_board.get_board(3).get_last_feedback_kind(), "freeze")

	screen.game_state.board.current_player = PLAYER2
	assert_false(screen.handle_cell_selected(3, 1),
		"Замороженная доска не принимает ход даже от применившего игрока")
	assert_true(screen.handle_cell_selected(4, 1),
		"Применивший игрок может ходить в другую доступную доску")
	assert_true(screen.game_state.is_board_frozen_for_player(PLAYER1, 3),
		"Freeze ждёт следующего валидного хода жертвы")


func test_game_screen_updates_hud_after_language_switch() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	assert_eq(screen.hud.get_restart_text(), "Restart")
	assert_eq(screen.hud.get_ability_button_text(), "")
	assert_eq(screen.player1_panel.get_ability_button_text(), "Spear")

	screen.hud.select_language("ru")
	await wait_process_frames(1)

	assert_eq(screen.hud.get_restart_text(), "Заново")
	assert_eq(screen.hud.get_language_code(), "ru")
	assert_eq(screen.hud.get_status_text(), "Поставь")
	assert_eq(screen.hud.get_ability_button_text(), "")
	assert_eq(screen.player1_panel.get_ability_button_text(), "Гарпун")
	assert_eq(screen.player1_panel.get_ability_tooltip_text(),
		"Выбери доску. После твоего хода соперник пойдёт туда.")


func test_game_screen_result_hint_and_locale_switch() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.win_beat_delay = 0.0
	screen.enter_ability_targeting()
	screen._on_game_won(PLAYER1)

	assert_false(screen.is_ability_targeting(), "Победа выключает ability targeting")
	assert_true(screen.is_fractality_active(), "Победа запускает Fractality перед result")
	assert_eq(screen.hud.get_status_text(), "Finish the pattern")
	assert_eq(_audio_manager().last_key, "fractality_prompt",
		"Старт Fractality запрашивает prompt sound")
	assert_true(screen.player1_panel.is_result_winner(), "Победитель подсвечен в боковой панели")

	screen.hud.select_language("ru")
	await wait_process_frames(1)

	assert_eq(screen.hud.get_status_text(), "Заверши паттерн",
		"Locale switch сохраняет статичный Fractality hint на русском")


func test_game_screen_fractality_success_clicks_all_random_targets() -> void:
	var screen: Control = GameScreen.new()
	screen.finisher_result_delay = 0.01
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(1)

	screen._on_game_won(PLAYER1)

	assert_true(screen.is_fractality_active(), "Победа запускает Fractality state")
	var targets: Array = screen.get_fractality_targets_for_test()
	assert_eq(targets.size(), 8, "Fractality создаёт 8 random target cells")
	for target: Vector2i in targets:
		assert_true(screen.handle_fractality_cell_selected(target.x, target.y),
			"Подсвеченная Fractality cell принимается")

	assert_false(screen.is_fractality_active(), "Успех завершает Fractality state")
	assert_true(screen.is_finisher_playing(), "Успех Fractality запускает payoff-сценку")
	assert_true(screen.finisher_scene.is_playing(), "FinisherScene видима до финального result")
	assert_eq(screen.finisher_scene.get_payoff_kind(), "spear")
	assert_eq(screen.hud.get_status_text(), "Scorched Paw finisher")
	assert_eq(_audio_manager().last_key, "finisher_victim_meow",
		"Success Fractality запрашивает finisher/victim audio keys")
	assert_true(screen.player2_panel.is_fractality_victim(),
		"Во время Fractality payoff проигравший получает finisher reaction")
	assert_eq(screen.game_state.game_won_by, PLAYER1, "Fractality не меняет победителя")

	screen.finish_finisher_for_test()

	assert_true(screen.is_finisher_playing(), "FinisherScene остаётся видимой на короткий просмотр")
	assert_false(screen.is_result_overlay_visible_for_test(), "Result overlay не появляется сразу поверх payoff")
	await wait_seconds(0.15)

	assert_false(screen.is_finisher_playing(), "После viewing delay payoff state завершён")
	assert_false(screen.finisher_scene.visible, "Перед result overlay finisher stage скрыт и не создаёт визуальный салат")
	assert_eq(screen.hud.get_status_text(), "Scorched Paw wins! Fractality!")
	assert_true(screen.is_result_overlay_visible_for_test(),
		"После finisher виден крупный result overlay с Restart/Menu")


func test_game_screen_fractality_wrong_cell_is_a_miss_not_instant_loss() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.win_beat_delay = 0.0
	screen._on_game_won(PLAYER1)
	var targets: Array = screen.get_fractality_targets_for_test()
	var wrong: Vector2i = _first_non_fractality_target(targets)
	var accepted: bool = screen.handle_fractality_cell_selected(wrong.x, wrong.y)

	assert_false(accepted, "Неверная клетка не засчитывается")
	assert_true(screen.is_fractality_active(),
		"Промах больше не завершает Fractality мгновенно — челлендж продолжается")
	assert_eq(screen.fractality_flow.misses, 1, "Промах засчитан как miss")
	assert_eq(screen.fractality_flow.filled_steps, 1,
		"Промах двигает визуальный таймер на 1 клетку вместо мгновенного провала")
	assert_false(screen.is_finisher_playing(), "Промах не запускает payoff-сценку")
	assert_false(screen.is_result_overlay_visible_for_test(),
		"Промах не показывает result overlay")
	assert_eq(screen.game_state.game_won_by, PLAYER1, "Промах не меняет итог партии")


func test_game_screen_fractality_timeout_finishes_match() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.win_beat_delay = 0.0
	screen.plain_win_delay = 0.0
	screen._on_game_won(PLAYER1)
	screen.finish_fractality_timeout_for_test()

	assert_false(screen.is_fractality_active(), "Timeout завершает Fractality")
	assert_false(screen.is_finisher_playing(), "Timeout не запускает payoff-сценку")
	assert_eq(screen.game_state.game_won_by, PLAYER1, "Timeout не меняет победителя")
	assert_eq(screen.hud.get_status_text(), "Scorched Paw wins!")
	assert_eq(screen.player2_panel.get_finisher_state_text(), "Sad wash")
	await wait_seconds(0.05)
	assert_true(screen.is_result_overlay_visible_for_test(),
		"После plain-win бита виден крупный result overlay")


func test_game_screen_restart_cancels_fractality() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.win_beat_delay = 0.0
	screen._on_game_won(PLAYER1)
	screen.restart_game()

	assert_false(screen.is_fractality_active(), "Restart отменяет Fractality")
	assert_false(screen.is_finisher_playing(), "Restart отменяет payoff state")
	assert_false(screen.finisher_scene.is_playing(), "Restart скрывает FinisherScene")
	assert_false(screen.is_result_overlay_visible_for_test(), "Restart скрывает result overlay")
	assert_false(screen.meta_board.has_fractality_mode_for_test(),
		"Restart очищает Fractality visual mode")
	assert_true(screen.game_state.game_active, "Restart начинает новую партию")
	assert_eq(screen.hud.get_status_text(), "Place a mark")


func test_game_screen_restart_ignores_stale_finisher_finished() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.win_beat_delay = 0.0
	screen._on_game_won(PLAYER1)
	for target: Vector2i in screen.get_fractality_targets_for_test():
		screen.handle_fractality_cell_selected(target.x, target.y)
	assert_true(screen.is_finisher_playing(), "Перед restart finisher активен")

	screen.restart_game()
	screen._on_finisher_finished()
	await wait_seconds(1.05)

	assert_true(screen.game_state.game_active, "Stale finisher callback не завершает новую партию")
	assert_false(screen.is_result_overlay_visible_for_test(),
		"Stale finisher callback не возвращает result overlay после restart")
	assert_eq(screen.hud.get_status_text(), "Place a mark")


func test_game_screen_pve_ai_win_auto_runs_fractality_success() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen.ai_fractality_click_delay = 0.01
	screen.finisher_result_delay = 0.01
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(1)
	screen.set_ai_fractality_forced_result_for_test(true)

	screen._on_game_won(PLAYER2)

	assert_true(screen.is_fractality_active(), "AI-победа тоже запускает Fractality")
	assert_true(screen.is_ai_fractality_active_for_test(), "AI-победа запускает auto Fractality")
	var targets: Array = screen.get_fractality_targets_for_test()
	assert_eq(targets.size(), 8, "AI Fractality тоже создаёт random challenge")
	assert_false(screen.handle_fractality_cell_selected(targets[0].x, targets[0].y),
		"Ручной ввод игрока игнорируется во время AI auto Fractality")
	assert_eq(screen.hud.get_status_text(), "AI performs Fractality")

	# Ждём фактического запуска payoff (AI авто-кликает 8 целей по 0.01с,
	# затем стартует finisher), а не фиксированной паузы: под нагрузкой полного
	# сьюта в 0.25с успевало пройти мало кадров и челлендж не завершался.
	await wait_until(func() -> bool: return screen.is_finisher_playing(), 2.0)

	assert_true(screen.is_finisher_playing(), "AI-победа запускает payoff-сценку после паттерна")
	assert_eq(screen.finisher_scene.get_payoff_kind(), "freeze",
		"Sub-Zero Fractality выбирает ледяной payoff")
	screen.finish_finisher_for_test()
	# Завершение финишера идёт через deferred + create_timer(finisher_result_delay),
	# поэтому ждём итогового состояния, а не фиксированной паузы. apply_fractality_outcome
	# синхронно ставит статус и victim/finisher-state, так что статус гейтит и проверки ниже.
	await wait_until(func() -> bool: return screen.hud.get_status_text() == "Sub-Furro wins! Fractality!", 2.0)

	assert_eq(screen.hud.get_status_text(), "Sub-Furro wins! Fractality!")
	assert_true(screen.player1_panel.is_fractality_victim(),
		"Sub-Zero Fractality применяет freeze payoff к проигравшему")
	assert_eq(screen.player1_panel.get_finisher_state_text(), "Frozen slip")


func test_game_screen_pve_ai_win_auto_fractality_fail_shows_plain_win() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen.ai_fractality_click_delay = 0.05
	screen.win_beat_delay = 0.0
	screen.plain_win_delay = 0.0
	_track_child(screen)
	await wait_process_frames(1)
	screen.set_ai_fractality_forced_result_for_test(false)

	screen._on_game_won(PLAYER2)
	await wait_seconds(0.35)

	assert_true(screen.get_fractality_clicked_for_test().size() > 0
		or screen.is_result_overlay_visible_for_test(),
		"AI fail показывает auto-клики или уже завершённый plain result")

	await wait_seconds(0.85)

	assert_false(screen.is_fractality_active(), "AI fail завершает Fractality")
	assert_false(screen.is_finisher_playing(), "AI fail не запускает payoff")
	assert_true(screen.is_result_overlay_visible_for_test(), "AI fail показывает result overlay")
	assert_eq(screen.hud.get_status_text(), "Sub-Furro wins!")


func test_game_screen_draw_starts_draw_scene_without_fractality() -> void:
	var screen: Control = GameScreen.new()
	screen.draw_result_delay = 0.01
	_track_child(screen)
	await wait_process_frames(1)

	screen._on_game_draw()

	assert_false(screen.is_fractality_active(), "Ничья не запускает Fractality pattern")
	assert_false(screen.is_finisher_playing(), "Ничья не запускает finisher")
	assert_true(screen.draw_scene.is_showing(), "Ничья запускает comic relief сценку")
	assert_true(screen.eye_blink.is_blinking_for_test(), "Ничья запускает моргание глаз кота в рамке")
	assert_eq(screen.player1_panel.get_sprite_state_key_for_test(), "draw",
		"При ничьей панель PLAYER1 показывает draw-state, а не lose_plain")
	assert_eq(screen.player1_panel.get_active_sprite_path_for_test(),
		"res://assets/sprites/characters/scorpion/draw_milk_anim_v1.png")
	assert_false(screen.is_result_overlay_visible_for_test(), "Ничья не перекрывает draw scene сразу")
	assert_eq(screen.draw_scene.get_title_text(), "Draw!")
	assert_eq(screen.hud.get_status_text(), "Milk break")
	assert_eq(_audio_manager().last_key, "milk_sip_loop", "DrawScene запрашивает draw audio keys")
	assert_true(_audio_manager().has_loop_for_test("draw", "milk_sip_loop"),
		"Milk sip loop остаётся активным до restart/menu")
	# Ждём фактического перехода к result overlay (deferred + create_timer на
	# draw_result_delay), а не фиксированной паузы: под нагрузкой полного сьюта
	# крупный delta-кадр заставлял тестовый таймер сработать раньше продакшн-таймера
	# и assert'ы выполнялись до показа overlay. Условие надёжнее произвольного wait.
	await wait_until(func() -> bool: return screen.is_result_overlay_visible_for_test(), 2.0)
	assert_true(screen.is_result_overlay_visible_for_test(), "После паузы ничья показывает Restart/Menu overlay")
	assert_false(screen.draw_scene.is_showing(), "Перед result overlay draw scene скрыта")

	screen.restart_game()

	assert_false(_audio_manager().has_loop_for_test("draw", "milk_sip_loop"),
		"Restart останавливает draw loop")
	assert_false(screen.eye_blink.is_blinking_for_test(), "Restart останавливает моргание глаз")


func test_game_screen_locale_switch_updates_finisher_and_draw_text() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.win_beat_delay = 0.0
	screen._on_game_won(PLAYER1)
	for target: Vector2i in screen.get_fractality_targets_for_test():
		screen.handle_fractality_cell_selected(target.x, target.y)
	screen.hud.select_language("ru")
	await wait_process_frames(1)

	assert_eq(screen.hud.get_status_text(), "Scorched Paw: финишер")
	assert_eq(screen.finisher_scene.get_status_text(), "Рывок гарпуном!")

	screen.finish_finisher_for_test()
	screen.restart_game()
	screen._on_game_draw()
	screen.hud.select_language("ru")
	await wait_process_frames(1)

	assert_eq(screen.draw_scene.get_title_text(), "Ничья!")
	assert_eq(screen.draw_scene.get_status_text(), "Молочный перерыв")


func test_project_starts_with_startup_splash() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"),
		"res://scenes/ui/startup_splash.tscn")


func test_startup_splash_uses_branding_assets_and_music() -> void:
	var splash: Control = StartupSplash.new()
	_track_child(splash)
	await wait_process_frames(2)

	assert_eq(splash.get_emblem_texture_path_for_test(),
		"res://assets/sprites/branding/fractality_cat_emblem.png")
	assert_eq(splash.get_wordmark_texture_path_for_test(),
		"res://assets/sprites/branding/fractality_wordmark.png")
	assert_eq(_audio_manager().last_scope, "music")
	assert_eq(_audio_manager().last_key, "splash_intro")


func test_startup_splash_skip_appears_and_opens_menu() -> void:
	var splash: Control = StartupSplash.new()
	_track_child(splash)
	await wait_seconds(1.1)

	assert_true(splash.is_skip_visible_for_test(), "Skip появляется после короткой задержки")

	var opened_menu: Control = splash.skip_for_test()
	created_nodes.append(opened_menu)
	await wait_process_frames(2)

	assert_not_null(opened_menu, "Skip открывает MainMenu")
	assert_eq(opened_menu.get_script(), MainMenu, "StartupSplash передаёт управление меню")


func test_fractality_success_requests_winner_voice() -> void:
	var audio_events: Array = []
	_audio_manager().audio_requested.connect(func(scope: String, key: String, path: String) -> void:
		audio_events.append([scope, key, path])
	)
	var screen: Control = GameScreen.new()
	screen.finisher_result_delay = 0.01
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(1)

	screen._on_game_won(PLAYER1)
	for target: Vector2i in screen.get_fractality_targets_for_test():
		screen.handle_fractality_cell_selected(target.x, target.y)
	screen.finish_finisher_for_test()
	await wait_seconds(0.2)

	assert_has(audio_events, ["character", "voice_fractality",
		"res://assets/audio/announcer/scorpion_wins.ogg"])


func test_game_screen_win_beat_precedes_fractality() -> void:
	var screen: Control = GameScreen.new()
	screen.win_beat_delay = 0.08
	_track_child(screen)
	await wait_process_frames(1)

	screen._on_game_won(PLAYER1)

	assert_false(screen.is_fractality_active(),
		"Win-beat проигрывается до запуска Fractality-челленджа")
	assert_true(screen.is_center_banner_visible_for_test(),
		"Win-beat показывает баннер победы")
	assert_eq(_audio_manager().last_scope, "announcer",
		"Win-beat запускает голос-аннонсер")

	await wait_seconds(0.22)

	assert_true(screen.is_fractality_active(),
		"После win-beat запускается Fractality-челлендж")


func test_finisher_scene_runs_extended_payoff() -> void:
	var scene: Control = FinisherScene.new()
	_track_child(scene)
	await wait_process_frames(1)

	assert_gt(scene.get_total_duration(), 2.0,
		"Finisher-баннер держится несколько секунд, а не мгновение")


func test_fail_fractality_shows_plain_beat_before_result() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.win_beat_delay = 0.0
	screen.plain_win_delay = 0.3
	screen._on_game_won(PLAYER1)
	screen.finish_fractality_timeout_for_test()

	assert_false(screen.is_result_overlay_visible_for_test(),
		"Во время plain-win бита result overlay ещё скрыт")
	assert_eq(screen.player2_panel.get_finisher_state_text(), "Sad wash",
		"Проигравший получает грустную реакцию во время бита")

	await wait_seconds(0.4)
	assert_true(screen.is_result_overlay_visible_for_test(),
		"После plain-win бита появляется result overlay")


func test_player_panel_runs_local_finisher_motion_for_loser() -> void:
	var panel: Control = PlayerPanel.new()
	_track_child(panel)
	await wait_process_frames(1)
	panel.set_character(SubZeroCharacter, "O")

	panel.set_finisher_state("loser", "freeze")
	assert_true(panel.has_finisher_motion_for_test(),
		"Лузер-панель запускает локальную finisher-анимацию")

	panel.clear_finisher_state()
	assert_false(panel.has_finisher_motion_for_test(), "clear гасит анимацию")
	assert_eq(panel.rotation, 0.0, "clear сбрасывает трансформации панели")


func test_main_menu_starts_pvp_game_screen() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	var screen = menu.start_pvp_for_test()
	await wait_process_frames(2)

	assert_eq(screen.game_state.mode, GameState.Mode.PVP, "PVP-кнопка запускает ручной режим")


func test_main_menu_starts_pve_game_screen() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	menu.select_ai_difficulty_for_test(AIPlayer.Difficulty.HARD)
	var screen = menu.start_pve_for_test()
	await wait_process_frames(2)

	assert_eq(screen.game_state.mode, GameState.Mode.PVE, "VS AI-кнопка запускает PVE")
	assert_eq(screen.ai_difficulty, AIPlayer.Difficulty.HARD, "VS AI получает выбранную сложность")


func test_main_menu_selects_options_before_starting() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	menu.select_mode_for_test(GameState.Mode.PVP)
	menu.select_ai_difficulty_for_test(AIPlayer.Difficulty.EXTRA_HARD)

	assert_null(menu.launched_game_screen, "Выбор режима и сложности не запускает матч")
	assert_eq(menu.get_selected_mode_for_test(), GameState.Mode.PVP)
	assert_eq(menu.get_start_text_for_test(), "Start")

	var screen = menu.start_selected_for_test()
	await wait_process_frames(2)

	assert_eq(screen.game_state.mode, GameState.Mode.PVP, "Матч стартует только через Start")


func test_main_menu_default_ai_difficulty_is_medium() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_eq(menu.get_selected_ai_difficulty_for_test(), AIPlayer.Difficulty.MEDIUM,
		"Меню стартует со средней сложностью")
	assert_eq(menu.get_difficulty_text_for_test(), "Medium")


func test_main_menu_uses_readable_character_preview_sprites() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_eq(menu.get_left_preview_sprite_path_for_test(),
		"res://assets/sprites/characters/scorpion/active_turn.png",
		"Меню не должно показывать мелкий inactive idle-кадр Scorched Paw")

	menu.select_next_player2_character_for_test()
	await wait_process_frames(1)
	assert_eq(menu.get_right_preview_sprite_path_for_test(),
		"res://assets/sprites/characters/shang_tsung/menu_preview_v2.png",
		"Shawmancer использует отдельный preview без обрезки и цветной подложки")


func test_main_menu_updates_after_language_switch() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_eq(menu.get_title_text(), "Choose mode")

	menu.select_language("ru")
	await wait_process_frames(1)

	assert_eq(menu.get_title_text(), "Выбор режима")
	assert_eq(menu.get_difficulty_text_for_test(), "Средняя")


## --- Bucket A: аудио/музыка UI ---

func test_main_menu_plays_battle_loop_on_ready() -> void:
	# Меню и матч теперь используют один и тот же loop, чтобы переход был
	# бесшовным (play_music идемпотентен для одинакового ключа).
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_eq(_audio_manager().last_scope, "music",
		"MainMenu на старте запускает фоновую музыку")
	assert_eq(_audio_manager().last_key, "battle_loop",
		"Меню играет тот же battle_loop, что и матч")


func test_main_menu_start_button_plays_match_start_sound() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)
	var events: Array = []
	_audio_manager().audio_requested.connect(func(scope: String, key: String, path: String) -> void:
		events.append([scope, key, path]))

	menu._on_start_pressed()
	await wait_process_frames(2)
	if menu.launched_game_screen != null:
		created_nodes.append(menu.launched_game_screen)

	assert_has(events, ["ui", "match_start", "res://assets/audio/ui/match_start.ogg"],
		"Кнопка Start играет отдельный confirm-звук перед стартом матча")


func test_main_menu_music_toggle_flips_state_and_button() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_true(_audio_manager().music_enabled, "По умолчанию музыка включена")
	assert_eq(menu.get_music_button_text_for_test(), "♪ On")

	menu.request_music_toggle_for_test()
	assert_false(_audio_manager().music_enabled, "Тумблер в меню выключает музыку")
	assert_eq(menu.get_music_button_text_for_test(), "♪ Off")

	menu.request_music_toggle_for_test()
	assert_true(_audio_manager().music_enabled, "Повторный тумблер снова включает музыку")
	assert_eq(menu.get_music_button_text_for_test(), "♪ On")


func test_hud_music_toggle_syncs_shared_music_state() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	assert_true(_audio_manager().music_enabled)
	assert_eq(screen.hud.get_music_button_text_for_test(), "♪ On")

	screen.hud.request_music_toggle_for_test()
	assert_false(_audio_manager().music_enabled,
		"Нижний HUD-тумблер выключает общий music state")
	assert_eq(screen.hud.get_music_button_text_for_test(), "♪ Off")

	screen.hud.request_music_toggle_for_test()
	assert_true(_audio_manager().music_enabled)
	assert_eq(screen.hud.get_music_button_text_for_test(), "♪ On")


func test_game_screen_fractality_timer_plays_last_second_sound() -> void:
	var screen: Control = GameScreen.new()
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(1)

	screen._on_game_won(PLAYER1)
	assert_true(screen.is_fractality_active(), "Победа запускает Fractality timer")
	assert_eq(_audio_manager().last_key, "fractality_prompt")

	# Ранние шаги заполнения (filled < TIMER_STEPS - 3 = 6) не тикают.
	screen._on_fractality_fill_advanced(3)
	assert_eq(_audio_manager().last_key, "fractality_prompt",
		"Вне последних 3 шагов timer-тик не звучит")

	# Последние 3 шага (6,7,8) играют timer_last_second.
	_audio_manager().reset_debug_state()
	screen._on_fractality_fill_advanced(6)
	assert_eq(_audio_manager().last_scope, "ui")
	assert_eq(_audio_manager().last_key, "timer_last_second",
		"Последние 3 шага играют timer_last_second")


func test_game_screen_win_beat_plays_match_win_before_announcer() -> void:
	var screen: Control = GameScreen.new()
	screen.win_beat_delay = 0.08
	_track_child(screen)
	await wait_process_frames(1)
	var events: Array = []
	_audio_manager().audio_requested.connect(func(scope: String, key: String, path: String) -> void:
		events.append([scope, key, path]))

	screen._on_game_won(PLAYER1)

	assert_has(events, ["ui", "match_win", "res://assets/audio/ui/match_win.ogg"],
		"Win-beat играет match_win стингер до announcer")


func test_game_screen_ability_hit_follows_ability_start() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.game_state.board.current_player = PLAYER2
	screen.game_state.use_ability(3)
	assert_eq(_audio_manager().last_key, "ability_start",
		"Активация способности сразу играет ability_start")

	await wait_seconds(0.3)

	assert_eq(_audio_manager().last_scope, "character")
	assert_eq(_audio_manager().last_key, "ability_hit",
		"Импакт способности (ability_hit) звучит чуть позже каста")


func test_game_screen_ducks_music_on_win_beat() -> void:
	var screen: Control = GameScreen.new()
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(1)

	assert_false(_audio_manager().last_duck, "На старте партии музыка не приглушена")

	screen._on_game_won(PLAYER1)
	assert_true(_audio_manager().last_duck, "Win-beat приглушает музыку под голос/SFX")

	screen.restart_game()
	assert_false(_audio_manager().last_duck, "Restart снимает приглушение музыки")


func test_game_screen_records_pve_win_via_stats_recorder() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(2)

	screen._on_game_won(PLAYER1)
	await wait_process_frames(1)

	var profile := get_node_or_null("/root/ProfileStore")
	assert_not_null(profile, "ProfileStore autoload должен быть доступен")
	assert_eq(profile.get_value("stats", "matches_played", 0), 1)
	assert_eq(profile.get_value("stats", "wins", 0), 1)
	assert_eq(profile.get_value("stats", "current_streak", 0), 1)


func test_game_screen_records_pve_draw_via_stats_recorder() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	_track_child(screen)
	await wait_process_frames(2)

	screen._on_game_draw()
	await wait_process_frames(1)

	var profile := get_node_or_null("/root/ProfileStore")
	assert_eq(profile.get_value("stats", "matches_played", 0), 1)
	assert_eq(profile.get_value("stats", "draws", 0), 1)


func test_tournament_hud_menu_quits_tournament_back_to_menu() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)
	menu.select_tournament_fighter_for_test(
		ScorpionCharacter, "x", [SubZeroCharacter, ShangTsungCharacter])
	await wait_process_frames(2)
	assert_true(menu.is_tournament_active_for_test(),
		"Tournament активен после select")
	var game_screen = menu.get_tournament_game_screen_for_test()
	assert_not_null(game_screen)

	# В Tournament-режиме клик по Menu в HUD должен полностью выйти из турнира.
	game_screen.menu_requested.emit()
	await wait_process_frames(2)

	assert_false(menu.is_tournament_active_for_test(),
		"Menu в HUD/overlay завершает турнир")


func test_destiny_back_button_returns_to_main_menu() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	menu.request_open_tournament_for_test()
	await wait_process_frames(1)
	assert_true(menu.is_destiny_screen_open_for_test(),
		"Tournament открывает DestinySelectScreen")
	assert_false(menu.is_menu_visible_for_test(),
		"Меню скрыто пока открыт экран выбора бойца")

	menu.get_destiny_screen_for_test().press_back_for_test()
	await wait_process_frames(2)

	assert_false(menu.is_destiny_screen_open_for_test(),
		"Кнопка Back закрывает DestinySelectScreen")
	assert_true(menu.is_menu_visible_for_test(),
		"После Back главное меню снова видно")
	assert_false(menu.is_tournament_active_for_test(),
		"Back не запускает турнир")


func test_tournament_overlay_configured_on_game_won() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)
	menu.select_tournament_fighter_for_test(
		ScorpionCharacter, "x", [SubZeroCharacter, ShangTsungCharacter])
	await wait_process_frames(2)
	var game_screen = menu.get_tournament_game_screen_for_test()

	# Симулируем выигрыш PLAYER1 (человек на стороне X).
	game_screen.game_state.game_won.emit(PLAYER1)
	await wait_process_frames(1)

	var overlay = game_screen.result_overlay
	assert_eq(overlay.tournament_label_key, "TOURNAMENT_NEXT_OPPONENT",
		"После победы в не-финальном матче overlay получает Next-opponent заголовок")
	assert_eq(overlay.tournament_action_continue_key, "TOURNAMENT_CONTINUE")
	assert_eq(overlay.tournament_action_quit_key, "TOURNAMENT_QUIT")


func test_tournament_side_o_puts_fighter_on_player1_slot() -> void:
	# Bug-фикс: при выборе стороны O человек всё равно играл за P1-character.
	# Контракт: chosen fighter -> player1_character, opponent -> player2_character,
	# независимо от side (т.к. в PVE человек = PLAYER1 хардкодом).
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)
	menu.select_tournament_fighter_for_test(
		SubZeroCharacter, "o", [ScorpionCharacter, RaidenCharacter])
	await wait_process_frames(2)
	var game_screen = menu.get_tournament_game_screen_for_test()

	assert_eq(game_screen.game_state.player1_character, SubZeroCharacter,
		"Выбранный fighter (Sub-Furro) сидит на player1 слоте (человек)")
	assert_eq(game_screen.game_state.player2_character, ScorpionCharacter,
		"Текущий opponent (Scorpion) на player2 слоте (AI)")


func test_tournament_side_o_win_by_player1_advances() -> void:
	# С human=PLAYER1 на стороне O победа PLAYER1 = победа человека = advance.
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)
	menu.select_tournament_fighter_for_test(
		SubZeroCharacter, "o", [ScorpionCharacter, RaidenCharacter])
	await wait_process_frames(2)
	var game_screen = menu.get_tournament_game_screen_for_test()

	game_screen.game_state.game_won.emit(PLAYER1)
	await wait_process_frames(1)
	assert_eq(game_screen.result_overlay.tournament_label_key,
		"TOURNAMENT_NEXT_OPPONENT",
		"PLAYER1-win на стороне O = победа человека, overlay показывает Next opponent")
	game_screen.result_overlay.request_tournament_continue_for_test()
	await wait_process_frames(2)

	assert_eq(menu.get_tournament_controller_for_test().get_current_opponent(),
		RaidenCharacter,
		"После Continue на стороне O идём ко второму X-opponent")


func test_tournament_overlay_continue_advances_to_next_match() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)
	menu.select_tournament_fighter_for_test(
		ScorpionCharacter, "x", [SubZeroCharacter, ShangTsungCharacter])
	await wait_process_frames(2)
	var game_screen = menu.get_tournament_game_screen_for_test()
	var first_opponent = menu.get_tournament_controller_for_test().get_current_opponent()
	assert_eq(first_opponent, SubZeroCharacter)

	# Победа -> overlay continue -> следующий матч с другим opponent.
	game_screen.game_state.game_won.emit(PLAYER1)
	await wait_process_frames(1)
	game_screen.result_overlay.request_tournament_continue_for_test()
	await wait_process_frames(2)

	var next_opponent = menu.get_tournament_controller_for_test().get_current_opponent()
	assert_eq(next_opponent, ShangTsungCharacter,
		"После Continue tournament перешёл ко второму opponent")


func test_main_menu_tournament_button_opens_destiny_screen() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_false(menu.is_destiny_screen_open_for_test())

	menu.request_open_tournament_for_test()
	await wait_process_frames(1)
	assert_true(menu.is_destiny_screen_open_for_test(),
		"Кнопка Tournament открывает DestinySelectScreen")

	# Закрываем (имитация выбора, который ведёт к TournamentController + GameScreen)
	menu.select_tournament_fighter_for_test(
		ScorpionCharacter, "x", [SubZeroCharacter, ShangTsungCharacter])
	await wait_process_frames(2)

	assert_false(menu.is_destiny_screen_open_for_test(),
		"После выбора fighter destiny screen закрыт")
	assert_true(menu.is_tournament_active_for_test(),
		"TournamentController активен с матчем")


func test_main_menu_stats_button_opens_panel() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_false(menu.is_stats_panel_open_for_test(),
		"По умолчанию панель Stats скрыта")

	menu.request_open_stats_for_test()
	await wait_process_frames(1)
	assert_true(menu.is_stats_panel_open_for_test(),
		"После клика по Stats — панель открыта")

	menu.request_close_stats_for_test()
	await wait_process_frames(1)
	assert_false(menu.is_stats_panel_open_for_test(),
		"После Close — снова скрыта")


func test_game_screen_records_fractality_success() -> void:
	var screen: Control = GameScreen.new()
	screen.initial_mode = GameState.Mode.PVE
	screen._ai_player = FakeAIPlayer.new()
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(2)

	screen._on_game_won(PLAYER1)
	await wait_process_frames(1)
	screen._on_fractality_finished(true, "")
	await wait_process_frames(1)

	var profile := get_node_or_null("/root/ProfileStore")
	assert_eq(profile.get_value("stats", "fractality_count", 0), 1,
		"Успешный Fractality инкрементит fractality_count")


func test_fractality_timer_filled_cell_is_bright_without_symbol() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(6, 6)  # левый нижний край (global_col 0)
	cell.set_fractality_state(false, false, PLAYER1, null, true)

	assert_eq(cell.get_mark_style_for_test(), "",
		"Таймерная клетка без символа X/O")
	assert_true(cell.is_timer_filled_for_test(),
		"Клетка помечена как заполненная таймером")


func test_fractality_edge_column_cell_is_not_clickable() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(6, 6)  # global_col 0 — крайний столбец
	cell.set_fractality_state(false, false, PLAYER1, null, false)
	watch_signals(cell)

	var accepted: bool = cell.try_select()

	assert_false(accepted, "Крайний столбец в fractality-режиме не кликается")
	assert_signal_not_emitted(cell, "cell_selected",
		"Клик по таймерной колонке не эмитит выбор")


func test_metaboard_marks_filled_timer_cells_in_fractality_mode() -> void:
	var meta = MetaBoard.new()
	_track_child(meta)
	await wait_process_frames(1)

	meta.refresh_fractality_challenge([Vector2i(1, 1)], [], PLAYER1, null,
		[Vector2i(6, 6), Vector2i(8, 8)])

	var left_cell: Button = meta.get_board(6).get_cell(6)
	var right_cell: Button = meta.get_board(8).get_cell(8)
	assert_true(left_cell.is_timer_filled_for_test(),
		"Левая нижняя таймерная клетка заполнена")
	assert_true(right_cell.is_timer_filled_for_test(),
		"Правая нижняя таймерная клетка заполнена")


func test_player_panel_flips_o_side_sprite_toward_center() -> void:
	var panel: PanelContainer = PlayerPanel.new()
	_track_child(panel)

	panel.set_character(SubZeroCharacter, "O")
	assert_true(panel.get_sprite_flip_for_test(),
		"Правый игрок (O) зеркалится — смотрит к центру/доске")

	panel.set_character(ScorpionCharacter, "X")
	assert_false(panel.get_sprite_flip_for_test(),
		"Левый игрок (X) не зеркалится")


func test_player_panel_normalizes_sprite_scale_across_states() -> void:
	# Bug: scorpion/idle нарисован мельче (кот ~60px против ~84px в остальных
	# спрайтах), поэтому в простое Скорпион «ужимался». Панель нормализует
	# видимый масштаб по bbox кота, чтобы размер не прыгал между состояниями.
	var thin: PanelContainer = PlayerPanel.new()
	_track_child(thin)
	thin.set_character(ScorpionCharacter, "X")

	var full: PanelContainer = PlayerPanel.new()
	_track_child(full)
	full.set_character(SubZeroCharacter, "O")
	await wait_process_frames(1)

	var h_thin: float = thin.get_visible_cat_height_for_test()
	var h_full: float = full.get_visible_cat_height_for_test()
	assert_gt(h_thin, 0.0, "Высота кота вычислена")
	assert_almost_eq(h_thin, h_full, 8.0,
		"Спрайты с разным масштабом кота нормализованы к единой видимой высоте")


func test_main_menu_has_disabled_quest_button_with_tooltip() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_eq(menu.get_quest_button_text_for_test(), "Quest",
		"Кнопка Quest подписана из QUEST_OPEN_BUTTON")
	assert_false(menu.is_quest_button_enabled_for_test(),
		"Кнопка Quest неактивна — заглушка будущего режима")
	assert_eq(menu.get_quest_tooltip_for_test(), "Rescue Princess Catana",
		"При наведении показывается название квеста")


func test_lightning_strike_spans_row_horizontally() -> void:
	var LightningStrikeScript = load("res://scripts/ui/lightning_strike.gd")
	var bolt: Control = LightningStrikeScript.new()
	_track_child(bolt)

	bolt.strike(Vector2(10, 50), Vector2(210, 50))

	var pts: PackedVector2Array = bolt.get_points_for_test()
	assert_gt(pts.size(), 2, "Молния состоит из множества изломов")
	assert_almost_eq(pts[0].x, 10.0, 1.0, "Начинается у левого края ряда")
	assert_almost_eq(pts[pts.size() - 1].x, 210.0, 1.0, "Заканчивается у правого края ряда")
	for p: Vector2 in pts:
		assert_true(p.x >= 9.0 and p.x <= 211.0, "Точки в пределах ряда по X")
		assert_lt(absf(p.y - 50.0), 12.0, "Вертикальное отклонение ограничено амплитудой")
	assert_true(bolt.is_playing_for_test(), "После strike молния активна")
	bolt.finish_for_test()


func test_metaboard_plays_lightning_on_row_clear() -> void:
	var meta = MetaBoard.new()
	_track_child(meta)
	await wait_process_frames(1)

	meta.play_lightning_row(0)

	assert_true(meta.has_active_lightning_for_test(),
		"Очистка глобального ряда запускает процедурную молнию-разряд")


func test_main_menu_places_modes_above_settings() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	# Tournament и Quest — это «что играть», стоят рядом с выбором mode (выше),
	# а AI difficulty и прочие настройки — ниже.
	assert_lt(menu.get_tournament_menu_index_for_test(), menu.get_difficulty_menu_index_for_test(),
		"Tournament стоит выше выбора сложности")
	assert_lt(menu.get_quest_menu_index_for_test(), menu.get_difficulty_menu_index_for_test(),
		"Quest стоит выше выбора сложности")


func test_finisher_demo_drives_match_to_fractality_finisher() -> void:
	var FinisherDemoScript = load("res://scripts/ui/finisher_demo.gd")
	var screen: Control = GameScreen.new()
	screen.win_beat_delay = 0.0
	screen.finisher_result_delay = 0.01
	_track_child(screen)
	await wait_process_frames(1)

	var demo = FinisherDemoScript.new()
	demo.step_seconds = 0.02
	screen.add_child(demo)
	demo.start(screen)

	# Демо форсит победу и авто-успех Fractality → должен дойти до finisher/Fractality.
	var reached: bool = await wait_until(
		func() -> bool: return screen.is_fractality_active() or screen.is_finisher_playing(), 4.0)
	demo.stop()

	assert_true(reached, "Демо доводит партию до Fractality/finisher для записи GIF")


func test_splash_demo_mode_launches_finisher_demo() -> void:
	var splash: Control = StartupSplash.new()
	splash.set_demo_override_for_test("finisher")
	_track_child(splash)
	await wait_process_frames(2)

	assert_true(splash.is_demo_running_for_test(),
		"?demo=finisher запускает finisher-демо вместо обычного splash→menu")
