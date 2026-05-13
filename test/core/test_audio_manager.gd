extends GutTest

var AudioManagerScript = load("res://scripts/core/audio_manager.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")


func test_audio_manager_ignores_empty_refs_safely() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	var played: bool = audio.play_character(ScorpionCharacter, "voice_fractality")

	assert_false(played, "Пустой audio ref не запускает playback")
	assert_eq(audio.last_scope, "character")
	assert_eq(audio.last_key, "voice_fractality")
	audio.free()


func test_audio_manager_records_ui_finisher_and_draw_keys() -> void:
	var audio: Node = AudioManagerScript.new()
	add_child(audio)

	audio.play_ui("fractality_prompt")
	assert_eq(audio.last_scope, "ui")
	assert_eq(audio.last_key, "fractality_prompt")

	audio.play_finisher(ScorpionCharacter, "finisher_impact")
	assert_eq(audio.last_scope, "finisher")
	assert_eq(audio.last_key, "finisher_impact")

	audio.play_draw("disco_jingle")
	assert_eq(audio.last_scope, "draw")
	assert_eq(audio.last_key, "disco_jingle")
	assert_eq(audio.request_count, 3)
	audio.free()
