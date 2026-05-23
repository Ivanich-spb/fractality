extends GutTest

## Тесты данных персонажей вертикального среза Phase 2.

var CharacterData = load("res://scripts/characters/character_data.gd")

const PLAYER1 := 1
const PLAYER2 := 2


func test_character_data_stores_core_fields() -> void:
	var character = CharacterData.new()
	character.internal_id = "scorpion"
	character.display_name = "Scorched Paw"
	character.player = PLAYER1
	character.faction = "X"
	character.color = Color("#FF4500")
	character.ability_id = "redirect_target_board"

	assert_eq(character.internal_id, "scorpion")
	assert_eq(character.display_name, "Scorched Paw")
	assert_eq(character.player, PLAYER1)
	assert_eq(character.faction, "X")
	assert_eq(character.color, Color("#FF4500"))
	assert_eq(character.ability_id, "redirect_target_board")


func test_character_data_declares_asset_contract_keys() -> void:
	assert_true(CharacterData.REQUIRED_SPRITE_REF_KEYS.has("portrait"))
	assert_true(CharacterData.REQUIRED_SPRITE_REF_KEYS.has("lose_fractality_victim"))
	assert_true(CharacterData.REQUIRED_SPRITE_REF_KEYS.has("mark_board_claim"))
	assert_true(CharacterData.REQUIRED_AUDIO_REF_KEYS.has("voice_fractality"))
	assert_true(CharacterData.REQUIRED_AUDIO_REF_KEYS.has("finisher_victim_meow"))


func test_vertical_slice_resources_define_expected_characters() -> void:
	var scorpion = load("res://resources/characters/scorpion.tres")
	var sub_zero = load("res://resources/characters/sub_zero.tres")
	var raiden = load("res://resources/characters/raiden.tres")
	var shang_tsung = load("res://resources/characters/shang_tsung.tres")

	assert_eq(scorpion.internal_id, "scorpion")
	assert_eq(scorpion.display_name, "Scorched Paw")
	assert_eq(scorpion.player, PLAYER1)
	assert_eq(scorpion.ability_id, "redirect_target_board")
	assert_true(scorpion.color.is_equal_approx(Color("#FF4500")))
	_assert_character_has_asset_ref_keys(scorpion)
	assert_eq(scorpion.sprite_refs["finisher_impact"],
		"res://assets/sprites/finishers/scorpion/impact.png")
	assert_eq(scorpion.sprite_refs["idle"],
		"res://assets/sprites/characters/scorpion/idle.png")
	assert_eq(scorpion.sprite_refs["draw"],
		"res://assets/sprites/characters/scorpion/draw_milk_anim_v1.png")
	assert_eq(scorpion.sprite_refs["mark_cell"],
		"res://assets/sprites/marks/scorpion/mark_cell.png")
	assert_eq(scorpion.audio_refs["finisher_impact"],
		"res://assets/audio/finishers/scorpion/impact.ogg")
	assert_eq(scorpion.audio_refs["mark_place"],
		"res://assets/audio/characters/scorpion/mark_place.ogg")
	assert_eq(scorpion.audio_refs["ability_start"],
		"res://assets/audio/characters/scorpion/ability_start.ogg")
	assert_eq(scorpion.audio_refs["ability_hit"],
		"res://assets/audio/characters/scorpion/ability_hit.ogg")
	assert_eq(scorpion.audio_refs["voice_fractality"],
		"res://assets/audio/announcer/scorpion_wins.ogg")
	assert_eq(scorpion.audio_refs["voice_win_plain"],
		"res://assets/audio/announcer/scorpion_wins.ogg")

	assert_eq(sub_zero.internal_id, "sub_zero")
	assert_eq(sub_zero.display_name, "Sub-Furro")
	assert_eq(sub_zero.player, PLAYER2)
	assert_eq(sub_zero.ability_id, "freeze_board")
	assert_true(sub_zero.color.is_equal_approx(Color("#00BFFF")))
	_assert_character_has_asset_ref_keys(sub_zero)
	assert_eq(sub_zero.sprite_refs["finisher_impact"],
		"res://assets/sprites/finishers/sub_zero/impact_v5.png")
	assert_eq(sub_zero.sprite_refs["idle"],
		"res://assets/sprites/characters/sub_zero/idle_v5.png")
	assert_eq(sub_zero.sprite_refs["draw"],
		"res://assets/sprites/characters/sub_zero/draw_milk_anim_v1.png")
	assert_eq(sub_zero.sprite_refs["mark_cell"],
		"res://assets/sprites/marks/sub_zero/mark_cell_v5.png")
	assert_eq(sub_zero.audio_refs["finisher_impact"],
		"res://assets/audio/finishers/sub_zero/impact.ogg")
	assert_eq(sub_zero.audio_refs["mark_place"],
		"res://assets/audio/characters/sub_zero/mark_place.ogg")
	assert_eq(sub_zero.audio_refs["voice_fractality"],
		"res://assets/audio/announcer/sub_zero_wins.ogg")
	assert_eq(sub_zero.audio_refs["voice_win_plain"],
		"res://assets/audio/announcer/sub_zero_wins.ogg")

	assert_eq(raiden.internal_id, "raiden")
	assert_eq(raiden.display_name, "Raithunder")
	assert_eq(raiden.player, PLAYER1)
	assert_eq(raiden.ability_id, "clear_horizontal_line")
	assert_true(raiden.color.is_equal_approx(Color("#00FFFF")))
	_assert_character_has_asset_ref_keys(raiden)
	assert_eq(raiden.sprite_refs["idle"],
		"res://assets/sprites/characters/raiden/idle_v1.png")
	assert_eq(raiden.sprite_refs["draw"],
		"res://assets/sprites/characters/raiden/draw_milk_anim_v1.png")
	assert_eq(raiden.sprite_refs["mark_cell"],
		"res://assets/sprites/marks/raiden/mark_cell_v1.png")
	assert_eq(raiden.audio_refs["mark_place"],
		"res://assets/audio/characters/raiden/mark_place.ogg")
	assert_eq(raiden.audio_refs["ability_start"],
		"res://assets/audio/characters/raiden/ability_start.ogg")

	assert_eq(shang_tsung.internal_id, "shang_tsung")
	assert_eq(shang_tsung.display_name, "Shawmancer")
	assert_eq(shang_tsung.player, PLAYER2)
	assert_eq(shang_tsung.ability_id, "erase_symbol")
	assert_true(shang_tsung.color.is_equal_approx(Color("#00FF80")))
	_assert_character_has_asset_ref_keys(shang_tsung)
	assert_eq(shang_tsung.sprite_refs["idle"],
		"res://assets/sprites/characters/shang_tsung/idle_v2.png")
	assert_eq(shang_tsung.sprite_refs["draw"],
		"res://assets/sprites/characters/shang_tsung/draw_milk_anim_v1.png")
	assert_eq(shang_tsung.sprite_refs["menu_preview"],
		"res://assets/sprites/characters/shang_tsung/menu_preview_v2.png")
	assert_eq(shang_tsung.sprite_refs["win_fractality"],
		"res://assets/sprites/characters/shang_tsung/win_fractality_v3.png")
	assert_eq(shang_tsung.sprite_refs["mark_cell"],
		"res://assets/sprites/marks/shang_tsung/mark_cell_v2.png")
	assert_eq(shang_tsung.sprite_refs["finisher_impact"],
		"res://assets/sprites/finishers/shang_tsung/impact_v2.png")


func test_fractality_panel_assets_are_four_frame_strips() -> void:
	var characters := [
		load("res://resources/characters/scorpion.tres"),
		load("res://resources/characters/sub_zero.tres"),
		load("res://resources/characters/raiden.tres"),
		load("res://resources/characters/shang_tsung.tres"),
	]
	var keys := [
		"win_fractality",
		"status_burned",
		"status_frozen",
		"status_pulled",
		"status_shocked",
		"status_soul_drained",
		"lose_fractality_victim",
	]
	for character in characters:
		for key: String in keys:
			_assert_sprite_strip_size(character, key, Vector2i(384, 96))


func test_fractality_victim_status_assets_are_not_duplicate_placeholders() -> void:
	var characters := [
		load("res://resources/characters/scorpion.tres"),
		load("res://resources/characters/sub_zero.tres"),
		load("res://resources/characters/raiden.tres"),
		load("res://resources/characters/shang_tsung.tres"),
	]
	var keys := [
		"status_burned",
		"status_frozen",
		"status_pulled",
		"status_shocked",
		"status_soul_drained",
		"lose_fractality_victim",
	]
	for character in characters:
		var unique_hashes := {}
		for key: String in keys:
			var asset_hash := _asset_sha256(str(character.sprite_refs.get(key, "")))
			assert_false(asset_hash.is_empty(), "%s:%s читается как PNG" % [character.internal_id, key])
			unique_hashes[asset_hash] = true
		assert_gt(unique_hashes.size(), 2,
			"%s victim/status assets не должны быть одним и тем же strip под разными ключами" % character.internal_id)


func test_current_fractality_victim_matrix_has_non_self_reaction_assets() -> void:
	var characters := [
		load("res://resources/characters/scorpion.tres"),
		load("res://resources/characters/sub_zero.tres"),
		load("res://resources/characters/raiden.tres"),
		load("res://resources/characters/shang_tsung.tres"),
	]
	var required_by_victim := {
		"scorpion": ["status_frozen", "status_shocked", "status_soul_drained"],
		"sub_zero": ["status_pulled", "status_burned", "status_shocked", "status_soul_drained"],
		"raiden": ["status_pulled", "status_burned", "status_frozen", "status_soul_drained"],
		"shang_tsung": ["status_pulled", "status_burned", "status_frozen", "status_shocked"],
	}
	for character in characters:
		var idle_hash := _asset_sha256(str(character.sprite_refs.get("idle", "")))
		assert_false(idle_hash.is_empty(), "%s idle strip читается как PNG" % character.internal_id)
		for key: String in required_by_victim[character.internal_id]:
			_assert_sprite_strip_size(character, key, Vector2i(384, 96))
			var asset_hash := _asset_sha256(str(character.sprite_refs.get(key, "")))
			assert_false(asset_hash.is_empty(), "%s:%s читается как PNG" % [character.internal_id, key])
			assert_false(asset_hash == idle_hash,
				"%s:%s должен быть реакцией на чужой Fractality, а не idle strip" % [character.internal_id, key])


func _assert_character_has_asset_ref_keys(character) -> void:
	for key: String in CharacterData.REQUIRED_SPRITE_REF_KEYS:
		assert_true(character.sprite_refs.has(key),
			"%s содержит sprite_refs[%s]" % [character.internal_id, key])
	for key: String in CharacterData.REQUIRED_AUDIO_REF_KEYS:
		assert_true(character.audio_refs.has(key),
			"%s содержит audio_refs[%s]" % [character.internal_id, key])


func _assert_sprite_strip_size(character, key: String, expected_size: Vector2i) -> void:
	var path := str(character.sprite_refs.get(key, ""))
	assert_false(path.is_empty(), "%s содержит sprite_refs[%s]" % [character.internal_id, key])
	var texture := load(path) as Texture2D
	assert_not_null(texture, "%s загружается для %s" % [path, key])
	if texture == null:
		return
	assert_eq(Vector2i(texture.get_width(), texture.get_height()), expected_size,
		"%s:%s должен быть 4-frame strip %s" % [character.internal_id, key, expected_size])


func _asset_sha256(path: String) -> String:
	if path.is_empty():
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(file.get_buffer(file.get_length()))
	return context.finish().hex_encode()
