extends GutTest

## Тесты данных персонажей вертикального среза Phase 2.

var CharacterData = load("res://scripts/characters/character_data.gd")

const PLAYER1 := 1
const PLAYER2 := 2


func test_character_data_stores_core_fields() -> void:
	var character = CharacterData.new()
	character.internal_id = "scorpion"
	character.display_name = "Scorpion"
	character.player = PLAYER1
	character.faction = "X"
	character.color = Color("#FF4500")
	character.ability_id = "redirect_target_board"

	assert_eq(character.internal_id, "scorpion")
	assert_eq(character.display_name, "Scorpion")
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

	assert_eq(scorpion.internal_id, "scorpion")
	assert_eq(scorpion.player, PLAYER1)
	assert_eq(scorpion.ability_id, "redirect_target_board")
	assert_true(scorpion.color.is_equal_approx(Color("#FF4500")))
	_assert_character_has_asset_ref_keys(scorpion)
	assert_eq(scorpion.sprite_refs["finisher_impact"],
		"res://assets/sprites/finishers/scorpion/impact.png")
	assert_eq(scorpion.sprite_refs["idle"],
		"res://assets/sprites/characters/scorpion/idle.png")
	assert_eq(scorpion.sprite_refs["mark_cell"],
		"res://assets/sprites/marks/scorpion/mark_cell.png")
	assert_eq(scorpion.audio_refs["finisher_impact"],
		"res://assets/audio/finishers/scorpion/impact.ogg")

	assert_eq(sub_zero.internal_id, "sub_zero")
	assert_eq(sub_zero.player, PLAYER2)
	assert_eq(sub_zero.ability_id, "freeze_board")
	assert_true(sub_zero.color.is_equal_approx(Color("#00BFFF")))
	_assert_character_has_asset_ref_keys(sub_zero)
	assert_eq(sub_zero.sprite_refs["finisher_impact"],
		"res://assets/sprites/finishers/sub_zero/impact.png")
	assert_eq(sub_zero.sprite_refs["idle"],
		"res://assets/sprites/characters/sub_zero/idle.png")
	assert_eq(sub_zero.sprite_refs["mark_cell"],
		"res://assets/sprites/marks/sub_zero/mark_cell.png")
	assert_eq(sub_zero.audio_refs["finisher_impact"],
		"res://assets/audio/finishers/sub_zero/impact.ogg")


func _assert_character_has_asset_ref_keys(character) -> void:
	for key: String in CharacterData.REQUIRED_SPRITE_REF_KEYS:
		assert_true(character.sprite_refs.has(key),
			"%s содержит sprite_refs[%s]" % [character.internal_id, key])
	for key: String in CharacterData.REQUIRED_AUDIO_REF_KEYS:
		assert_true(character.audio_refs.has(key),
			"%s содержит audio_refs[%s]" % [character.internal_id, key])
