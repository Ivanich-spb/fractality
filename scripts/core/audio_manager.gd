class_name FractalityAudioManager
extends Node

## Единая точка аудио playback. Пустые refs безопасно пропускаются.

signal audio_requested(scope: String, key: String, path: String)

const ONE_SHOT_DEDUP_FRAMES := 1

const UI_AUDIO_REFS := {
	"click": "res://assets/audio/ui/click.ogg",
	"hover": "",
	"invalid": "res://assets/audio/ui/invalid.ogg",
	"timer_tick": "",
	"timer_last_second": "res://assets/audio/ui/timer_last_second.ogg",
	"fractality_prompt": "res://assets/audio/ui/fractality_prompt.ogg",
	"fractality_success": "res://assets/audio/ui/fractality_success.ogg",
	"fractality_fail": "res://assets/audio/ui/fractality_fail.ogg",
	"match_start": "res://assets/audio/ui/match_start.ogg",
	"match_win": "res://assets/audio/ui/match_win.ogg",
}

const DRAW_AUDIO_REFS := {
	"disco_jingle": "res://assets/audio/draw_scene/disco_jingle.ogg",
	"milk_sip_loop": "res://assets/audio/draw_scene/milk_sip_loop.ogg",
	"happy_meow_left": "",
	"happy_meow_right": "",
}

const MUSIC_REFS := {
	"splash_intro": "res://assets/audio/music/splash_intro.ogg",
	"menu_loop": "res://assets/audio/music/menu_loop.ogg",
	"battle_loop": "res://assets/audio/music/battle_loop.ogg",
}

## Только реально проигрываемые через play_announcer ключи.
## Линии «{cat} wins!» — character-scoped (play_character → audio_refs из .tres).
const ANNOUNCER_REFS := {
	"fractality_title": "res://assets/audio/announcer/fractality_title.ogg",
	"finish_him": "res://assets/audio/announcer/finish_him.ogg",
	"choose_your_destiny": "res://assets/audio/announcer/choose_your_destiny.ogg",
}

var last_scope: String = ""
var last_key: String = ""
var last_path: String = ""
var last_duck: bool = false
var request_count: int = 0
var sfx_enabled: bool = true
var music_enabled: bool = true
var settings_path: String = "user://settings.cfg"

var _music_player: AudioStreamPlayer
var _last_music_key: String = ""
var _music_base_db: float = 0.0
const MUSIC_LOOP_VOLUME_DB := -13.0
const MUSIC_INTRO_VOLUME_DB := -4.0
const MUSIC_DUCK_OFFSET_DB := -14.0
var _announcer_player: AudioStreamPlayer
var _loop_players: Dictionary = {}
var _last_playback_frame_by_id: Dictionary = {}


func _ready() -> void:
	music_enabled = _load_music_pref()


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
	if key.ends_with("_loop"):
		return _play_loop_from_path("draw", key, str(DRAW_AUDIO_REFS.get(key, "")))
	return _play_from_path("draw", key, str(DRAW_AUDIO_REFS.get(key, "")))


func play_announcer(key: String) -> bool:
	if not sfx_enabled:
		return _record_request("announcer", key, str(ANNOUNCER_REFS.get(key, "")))

	var path := str(ANNOUNCER_REFS.get(key, ""))
	_record_request("announcer", key, path)
	if not _audio_path_exists(path):
		return false

	var stream := _load_audio_stream(path)
	if stream == null:
		return false

	if _announcer_player == null:
		_announcer_player = AudioStreamPlayer.new()
		add_child(_announcer_player)
	_announcer_player.stream = stream
	_announcer_player.play()
	return true


func play_music(key: String) -> bool:
	# Идемпотентность: если тот же loop уже крутится — no-op, чтобы переходы
	# меню↔матч не рестартовали трек с начала (бесшовная background-музыка).
	if key == _last_music_key and _music_player != null and _music_player.playing:
		return true
	_last_music_key = key
	if not music_enabled:
		return _record_request("music", key, str(MUSIC_REFS.get(key, "")))

	var path := str(MUSIC_REFS.get(key, ""))
	_record_request("music", key, path)
	if not _audio_path_exists(path):
		return false

	var stream := _load_audio_stream(path)
	if stream == null:
		return false
	# Фоновые лупы (menu/battle) зацикливаем; splash_intro — однократный.
	if key.ends_with("_loop") and stream is AudioStreamOggVorbis:
		stream.loop = true

	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		add_child(_music_player)
	# Фоновые лупы тише, чем заставочный intro; запоминаем базу для дакинга.
	_music_base_db = MUSIC_LOOP_VOLUME_DB if key.ends_with("_loop") else MUSIC_INTRO_VOLUME_DB
	_music_player.volume_db = _music_base_db
	_music_player.stream = stream
	_music_player.play()
	return true


## Приглушает музыку на концовках (win/draw), чтобы были слышны SFX и голоса.
func duck_music(ducked: bool) -> void:
	last_duck = ducked
	if _music_player == null:
		return
	var target := (_music_base_db + MUSIC_DUCK_OFFSET_DB) if ducked else _music_base_db
	var tween := create_tween()
	tween.tween_property(_music_player, "volume_db", target, 0.4)


func stop_music() -> void:
	if _music_player != null:
		_music_player.stop()
		_music_player.volume_db = 0.0


func fade_out_music(seconds: float = 0.35) -> void:
	if _music_player == null or not _music_player.playing:
		return
	var player := _music_player
	var tween := create_tween()
	tween.tween_property(player, "volume_db", -42.0, maxf(seconds, 0.01))
	tween.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.stop()
			player.volume_db = 0.0
	)


func stop_announcer() -> void:
	if _announcer_player != null:
		_announcer_player.stop()


func stop_draw_loop() -> void:
	stop_loop("draw", "milk_sip_loop")


func stop_loop(scope: String, key: String) -> void:
	var request_id := _request_id(scope, key)
	if not _loop_players.has(request_id):
		return
	var player = _loop_players[request_id]
	_loop_players.erase(request_id)
	if player != null and is_instance_valid(player):
		player.stop()
		player.queue_free()


func stop_all_loops() -> void:
	for request_id: String in _loop_players.keys():
		var player = _loop_players[request_id]
		if player != null and is_instance_valid(player):
			player.stop()
			player.queue_free()
	_loop_players.clear()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	if not enabled:
		stop_all_loops()
		stop_announcer()


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	_save_music_pref(enabled)
	if enabled:
		if not _last_music_key.is_empty():
			play_music(_last_music_key)
	else:
		stop_music()


func _load_music_pref() -> bool:
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return true
	return bool(config.get_value("audio", "music_enabled", true))


func _save_music_pref(enabled: bool) -> void:
	var config := ConfigFile.new()
	config.load(settings_path)
	config.set_value("audio", "music_enabled", enabled)
	config.save(settings_path)


func reset_debug_state() -> void:
	last_scope = ""
	last_key = ""
	last_path = ""
	last_duck = false
	request_count = 0
	_last_playback_frame_by_id.clear()
	# Сбрасываем и музыкальное состояние, чтобы идемпотентность play_music не
	# скрывала запуск трека в следующем тесте.
	_last_music_key = ""
	if _music_player != null and is_instance_valid(_music_player):
		_music_player.stop()


func has_loop_for_test(scope: String, key: String) -> bool:
	var player = _loop_players.get(_request_id(scope, key))
	return player != null and is_instance_valid(player)


func _play_from_path(scope: String, key: String, path: String) -> bool:
	_record_request(scope, key, path)

	if not _audio_path_exists(path):
		return false
	if _should_suppress_one_shot(scope, key):
		return false

	var stream := _load_audio_stream(path)
	if stream == null:
		return false

	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return true


func _play_loop_from_path(scope: String, key: String, path: String) -> bool:
	_record_request(scope, key, path)

	if not _audio_path_exists(path):
		return false

	var stream := _load_audio_stream(path)
	if stream == null:
		return false
	if stream is AudioStreamOggVorbis:
		stream.loop = true

	stop_loop(scope, key)
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	_loop_players[_request_id(scope, key)] = player
	player.play()
	return true


func _record_request(scope: String, key: String, path: String) -> bool:
	last_scope = scope
	last_key = key
	last_path = path
	request_count += 1
	audio_requested.emit(scope, key, path)
	return false


func _should_suppress_one_shot(scope: String, key: String) -> bool:
	var request_id := _request_id(scope, key)
	var frame := Engine.get_process_frames()
	var last_frame := int(_last_playback_frame_by_id.get(request_id, -1000))
	_last_playback_frame_by_id[request_id] = frame
	return frame - last_frame < ONE_SHOT_DEDUP_FRAMES


func _request_id(scope: String, key: String) -> String:
	return "%s:%s" % [scope, key]


func _audio_path_exists(path: String) -> bool:
	return not path.is_empty() and (ResourceLoader.exists(path) or FileAccess.file_exists(path))


func _load_audio_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if FileAccess.file_exists(path) and path.get_extension().to_lower() == "ogg":
		return AudioStreamOggVorbis.load_from_file(path)
	return null
