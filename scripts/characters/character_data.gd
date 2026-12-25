extends Resource
class_name CharacterData

@export_group("Character Information")
@export var character_id: String = ""
@export var character_name: String = ""
@export var character_title: String = ""
@export_multiline var description: String = ""
@export var portrait_symbol: String = ""
@export var portrait_color: Color = Color.WHITE
@export var accent_color: Color = Color.WHITE

@export_group("Starting Stats")
@export var max_hp: int = 80
@export var max_energy: int = 3

@export_group("Starting Ability")
@export var ability_id: String = ""
@export var ability_name: String = ""
@export_multiline var ability_description: String = ""

@export_group("Starting Deck")
@export var starting_deck: Array[CardData] = []
