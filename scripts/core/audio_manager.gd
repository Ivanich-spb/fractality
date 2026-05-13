class_name FractalityAudioManager
extends Node

## Единая точка аудио playback. Пустые refs безопасно пропускаются.

signal audio_requested(scope: String, key: String, path: String)

const UI_AUDIO_REFS := {
	"click": "",
	"hover": "",
	"invalid": "",
	"timer_tick": "",
	"timer_last_second": "",
	"fractality_prompt": "",
	"fractality_success": "",
	"fractality_fail": "",
	"match_start": "",
	"match_win": "",
}

const DRAW_AUDIO_REFS := {
	"disco_jingle": "",
	"milk_sip_loop": "",
	"happy_meow_left": "",
	"happy_meow_right": "",
}

var last_scope: String = ""
var last_key: String = ""
var last_path: String = ""
var request_count: int = 0


func play_ui(key: String) -> bool:
	return _play_from_path("ui", key, str(UI_AUDIO_REFS.get(key, "")))


func play_character(character, key: String) -> bool:
	var path := ""
	if character != null:
		path = str(character.audio_refs.get(key, ""))
	return _play_from_path("character", key, path)


func play_finisher(character, key: String) -> bool:
	var path := ""
	if character != null:
		path = str(character.audio_refs.get(key, ""))
	return _play_from_path("finisher", key, path)


func play_draw(key: String) -> bool:
	return _play_from_path("draw", key, str(DRAW_AUDIO_REFS.get(key, "")))


func reset_debug_state() -> void:
	last_scope = ""
	last_key = ""
	last_path = ""
	request_count = 0


func _play_from_path(scope: String, key: String, path: String) -> bool:
	last_scope = scope
	last_key = key
	last_path = path
	request_count += 1
	audio_requested.emit(scope, key, path)

	if path.is_empty() or not ResourceLoader.exists(path):
		return false

	var stream := load(path) as AudioStream
	if stream == null:
		return false

	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return true
