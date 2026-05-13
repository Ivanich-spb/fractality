class_name FractalityAudioManager
extends Node

## Единая точка аудио playback. Пустые refs безопасно пропускаются.

signal audio_requested(scope: String, key: String, path: String)

const UI_AUDIO_REFS := {
	"click": "res://assets/audio/ui/click.ogg",
	"hover": "",
	"invalid": "res://assets/audio/ui/invalid.ogg",
	"timer_tick": "",
	"timer_last_second": "",
	"fractality_prompt": "res://assets/audio/ui/fractality_prompt.ogg",
	"fractality_success": "res://assets/audio/ui/fractality_success.ogg",
	"fractality_fail": "res://assets/audio/ui/fractality_fail.ogg",
	"match_start": "",
	"match_win": "",
}

const DRAW_AUDIO_REFS := {
	"disco_jingle": "res://assets/audio/draw_scene/disco_jingle.ogg",
	"milk_sip_loop": "res://assets/audio/draw_scene/milk_sip_loop.ogg",
	"happy_meow_left": "",
	"happy_meow_right": "",
}

const MUSIC_REFS := {
	"menu_loop": "res://assets/audio/music/menu_loop.ogg",
	"battle_loop": "res://assets/audio/music/battle_loop.ogg",
}

var last_scope: String = ""
var last_key: String = ""
var last_path: String = ""
var request_count: int = 0
var sfx_enabled: bool = true
var music_enabled: bool = true

var _music_player: AudioStreamPlayer


func play_ui(key: String) -> bool:
	if not sfx_enabled:
		return _record_request("ui", key, str(UI_AUDIO_REFS.get(key, "")))
	return _play_from_path("ui", key, str(UI_AUDIO_REFS.get(key, "")))


func play_character(character, key: String) -> bool:
	var path := ""
	if character != null:
		path = str(character.audio_refs.get(key, ""))
	if not sfx_enabled:
		return _record_request("character", key, path)
	return _play_from_path("character", key, path)


func play_finisher(character, key: String) -> bool:
	var path := ""
	if character != null:
		path = str(character.audio_refs.get(key, ""))
	if not sfx_enabled:
		return _record_request("finisher", key, path)
	return _play_from_path("finisher", key, path)


func play_draw(key: String) -> bool:
	if not sfx_enabled:
		return _record_request("draw", key, str(DRAW_AUDIO_REFS.get(key, "")))
	return _play_from_path("draw", key, str(DRAW_AUDIO_REFS.get(key, "")))


func play_music(key: String) -> bool:
	if not music_enabled:
		return _record_request("music", key, str(MUSIC_REFS.get(key, "")))

	var path := str(MUSIC_REFS.get(key, ""))
	_record_request("music", key, path)
	if path.is_empty() or not ResourceLoader.exists(path):
		return false

	var stream := load(path) as AudioStream
	if stream == null:
		return false

	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		add_child(_music_player)
	_music_player.stream = stream
	_music_player.play()
	return true


func stop_music() -> void:
	if _music_player != null:
		_music_player.stop()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if not enabled:
		stop_music()


func reset_debug_state() -> void:
	last_scope = ""
	last_key = ""
	last_path = ""
	request_count = 0


func _play_from_path(scope: String, key: String, path: String) -> bool:
	_record_request(scope, key, path)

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


func _record_request(scope: String, key: String, path: String) -> bool:
	last_scope = scope
	last_key = key
	last_path = path
	request_count += 1
	audio_requested.emit(scope, key, path)
	return false
