extends GutTest

var AudioManagerScript = load("res://scripts/core/audio_manager.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")


func test_audio_manager_ignores_empty_refs_safely() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	var played: bool = audio.play_character(ScorpionCharacter, "voice_draw")

	assert_false(played, "Пустой audio ref не запускает playback")
	assert_eq(audio.last_scope, "character")
	assert_eq(audio.last_key, "voice_draw")
	audio.free()


func test_audio_manager_records_ui_finisher_and_draw_keys() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	audio.play_ui("fractality_prompt")
	assert_eq(audio.last_scope, "ui")
	assert_eq(audio.last_key, "fractality_prompt")
	assert_eq(audio.last_path, "res://assets/audio/ui/fractality_prompt.ogg")

	audio.play_finisher(ScorpionCharacter, "finisher_impact")
	assert_eq(audio.last_scope, "finisher")
	assert_eq(audio.last_key, "finisher_impact")
	assert_eq(audio.last_path, "res://assets/audio/finishers/scorpion/impact.ogg")

	audio.play_draw("disco_jingle")
	assert_eq(audio.last_scope, "draw")
	assert_eq(audio.last_key, "disco_jingle")
	assert_eq(audio.last_path, "res://assets/audio/draw_scene/disco_jingle.ogg")

	audio.play_announcer("fractality_title")
	assert_eq(audio.last_scope, "announcer")
	assert_eq(audio.last_key, "fractality_title")
	assert_eq(audio.last_path, "res://assets/audio/announcer/fractality_title.ogg")

	audio.play_character(ScorpionCharacter, "voice_fractality")
	assert_eq(audio.last_scope, "character")
	assert_eq(audio.last_key, "voice_fractality")
	assert_eq(audio.last_path, "res://assets/audio/announcer/scorpion_wins.ogg",
		"Победная линия — единый character-scoped {char}_wins.ogg")

	audio.play_announcer("finish_him")
	assert_eq(audio.last_scope, "announcer")
	assert_eq(audio.last_key, "finish_him")
	assert_eq(audio.last_path, "res://assets/audio/announcer/finish_him.ogg")

	audio.play_ui("match_start")
	assert_eq(audio.last_key, "match_start")
	assert_eq(audio.last_path, "res://assets/audio/ui/match_start.ogg")
	assert_eq(audio.request_count, 7)
	audio.free()


func test_audio_manager_music_pref_persists() -> void:
	var temp := "user://test_audio_pref.cfg"
	if FileAccess.file_exists(temp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))

	var a: Node = AudioManagerScript.new()
	a.settings_path = temp
	add_child(a)
	assert_true(a.music_enabled, "По умолчанию музыка включена")
	a.set_music_enabled(false)
	a.free()

	var b: Node = AudioManagerScript.new()
	b.settings_path = temp
	add_child(b)
	assert_false(b.music_enabled, "Флаг музыки персистится между сессиями")
	b.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))


func test_audio_manager_resolves_new_audio_keys() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	audio.play_music("battle_loop")
	assert_eq(audio.last_path, "res://assets/audio/music/battle_loop.ogg")
	audio.play_ui("match_win")
	assert_eq(audio.last_path, "res://assets/audio/ui/match_win.ogg")
	audio.play_ui("timer_last_second")
	assert_eq(audio.last_path, "res://assets/audio/ui/timer_last_second.ogg")
	audio.play_character(ScorpionCharacter, "ability_hit")
	assert_eq(audio.last_path, "res://assets/audio/characters/scorpion/ability_hit.ogg")
	audio.free()


func test_audio_manager_draw_loop_can_stop_safely() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	audio.play_draw("milk_sip_loop")
	assert_eq(audio.last_scope, "draw")
	assert_eq(audio.last_key, "milk_sip_loop")

	audio.stop_draw_loop()
	assert_false(audio.has_loop_for_test("draw", "milk_sip_loop"),
		"Draw loop можно остановить при restart/menu")
	audio.free()


func test_audio_manager_play_music_is_idempotent_for_same_key() -> void:
	# Bug: повторный play_music(тот_же_ключ) перезапускал loop с начала, что
	# давало «дёрг» при переходе меню→матч (GameScreen._ready вызывает то же,
	# что уже играет). Контракт: вторая попытка с тем же ключом — no-op,
	# request_count не растёт; player не пересоздаётся.
	var audio: Node = AudioManagerScript.new()
	audio.settings_path = "user://test_idempotent_music.cfg"
	add_child(audio)

	audio.play_music("battle_loop")
	var first_player = audio._music_player
	var requests_after_first: int = audio.request_count

	audio.play_music("battle_loop")

	assert_same(audio._music_player, first_player,
		"Тот же player — не пересоздаём")
	assert_eq(audio.request_count, requests_after_first,
		"Идемпотентный play_music не пишет повторный request")

	# Другой ключ всё ещё переключает.
	audio.play_music("menu_loop")
	assert_eq(audio.last_key, "menu_loop")
	audio.free()
	if FileAccess.file_exists("user://test_idempotent_music.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_idempotent_music.cfg"))


func test_audio_manager_music_methods_are_safe() -> void:
	var temp := "user://test_audio_methods.cfg"
	var audio: Node = AudioManagerScript.new()
	# Temp settings_path: тест не должен перезаписывать реальный user cfg.
	audio.settings_path = temp
	add_child(audio)

	var played: bool = audio.play_music("menu_loop")
	assert_true(played, "Существующий music loop проигрывается")
	assert_eq(audio.last_scope, "music")
	assert_eq(audio.last_key, "menu_loop")
	assert_eq(audio.last_path, "res://assets/audio/music/menu_loop.ogg")

	audio.set_music_enabled(false)
	var played_off: bool = audio.play_music("battle_loop")
	assert_false(played_off, "При выключенной музыке play_music не запускает звук")
	assert_eq(audio.last_path, "res://assets/audio/music/battle_loop.ogg")
	audio.stop_music()
	audio.free()
	if FileAccess.file_exists(temp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))


func test_audio_manager_sfx_toggle_records_without_playing() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	audio.set_sfx_enabled(false)
	var played: bool = audio.play_ui("invalid")

	assert_false(played)
	assert_eq(audio.last_scope, "ui")
	assert_eq(audio.last_key, "invalid")
	assert_eq(audio.last_path, "res://assets/audio/ui/invalid.ogg")
	audio.free()
