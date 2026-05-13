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


func _audio_manager(owner: Node):
	return owner.get_node_or_null("/root/AudioManager")
