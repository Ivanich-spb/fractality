class_name MatchAudioBridge
extends RefCounted


func play_ui(owner: Node, key: String) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("play_ui"):
		audio.play_ui(key)


func play_character(owner: Node, character, key: String) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("play_character"):
		audio.play_character(character, key)


func play_finisher(owner: Node, character, key: String) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("play_finisher"):
		audio.play_finisher(character, key)


func play_draw(owner: Node, key: String) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("play_draw"):
		audio.play_draw(key)


func play_announcer(owner: Node, key: String) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("play_announcer"):
		audio.play_announcer(key)


func play_music(owner: Node, key: String) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("play_music"):
		audio.play_music(key)


func fade_out_music(owner: Node, seconds: float = 0.35) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("fade_out_music"):
		audio.fade_out_music(seconds)


func stop_music(owner: Node) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("stop_music"):
		audio.stop_music()


func duck_music(owner: Node, ducked: bool) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("duck_music"):
		audio.duck_music(ducked)


func set_music_enabled(owner: Node, enabled: bool) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("set_music_enabled"):
		audio.set_music_enabled(enabled)


func is_music_enabled(owner: Node) -> bool:
	var audio = _audio_manager(owner)
	if audio != null and "music_enabled" in audio:
		return bool(audio.music_enabled)
	return true


func stop_announcer(owner: Node) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("stop_announcer"):
		audio.stop_announcer()


func stop_draw_loop(owner: Node) -> void:
	var audio = _audio_manager(owner)
	if audio != null and audio.has_method("stop_draw_loop"):
		audio.stop_draw_loop()


func _audio_manager(owner: Node):
	return owner.get_node_or_null("/root/AudioManager")
