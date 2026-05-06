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


func test_vertical_slice_resources_define_expected_characters() -> void:
	var scorpion = load("res://resources/characters/scorpion.tres")
	var sub_zero = load("res://resources/characters/sub_zero.tres")

	assert_eq(scorpion.internal_id, "scorpion")
	assert_eq(scorpion.player, PLAYER1)
	assert_eq(scorpion.ability_id, "redirect_target_board")
	assert_true(scorpion.color.is_equal_approx(Color("#FF4500")))

	assert_eq(sub_zero.internal_id, "sub_zero")
	assert_eq(sub_zero.player, PLAYER2)
	assert_eq(sub_zero.ability_id, "freeze_board")
	assert_true(sub_zero.color.is_equal_approx(Color("#00BFFF")))
