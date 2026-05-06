class_name CharacterData
extends Resource

## Данные персонажа для вертикального среза.
## Имена пока являются внутренними reference-архетипами.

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
