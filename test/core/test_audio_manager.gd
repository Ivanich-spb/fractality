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


func test_audio_manager_music_methods_are_safe_without_files() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	var played: bool = audio.play_music("menu_loop")

	assert_false(played, "Отсутствующий music loop безопасно пропускается")
	assert_eq(audio.last_scope, "music")
	assert_eq(audio.last_key, "menu_loop")
	assert_eq(audio.last_path, "res://assets/audio/music/menu_loop.ogg")

	audio.set_music_enabled(false)
	audio.play_music("splash_intro")
	assert_eq(audio.last_path, "res://assets/audio/music/splash_intro.ogg")
	audio.play_music("battle_loop")
	assert_eq(audio.last_path, "res://assets/audio/music/battle_loop.ogg")
	audio.stop_music()
	audio.free()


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
