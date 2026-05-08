class_name CharacterData
extends Resource

## Данные персонажа для вертикального среза.
## Имена пока являются внутренними reference-архетипами.

const REQUIRED_SPRITE_REF_KEYS: Array[String] = [
	"portrait",
	"idle",
	"active_turn",
	"thinking",
	"place_mark",
	"ability_start",
	"ability_success",
	"win_plain",
	"win_fractality",
	"lose_plain",
	"lose_fractality_victim",
	"draw",
	"hurt",
	"status_frozen",
	"status_burned",
	"status_pulled",
	"mark_cell",
	"mark_cell_pop",
	"mark_board_claim",
	"mark_fractality_trace",
	"finisher_setup",
	"finisher_impact",
	"finisher_victim_loop",
	"finisher_aftermath",
]

const REQUIRED_AUDIO_REF_KEYS: Array[String] = [
	"voice_win_plain",
	"voice_fractality",
	"voice_lose",
	"voice_hurt",
	"voice_draw",
	"ability_start",
	"ability_hit",
	"mark_place",
	"finisher_setup",
	"finisher_impact",
	"finisher_victim_meow",
	"finisher_announcer",
]

@export var internal_id: String = ""
@export var display_name: String = ""
@export var player: int = 0
@export var faction: String = ""
@export var color: Color = Color.WHITE
@export var symbol_style: String = ""
@export var ability_id: String = ""
@export var fractality_pattern: Array[Vector2i] = []
@export var audio_refs: Dictionary = {}
@export var sprite_refs: Dictionary = {}
