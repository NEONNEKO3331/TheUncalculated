extends Node

const CharacterDataScript = preload("res://scripts/characters/character_data.gd")

# Player data
var player_hp: int = 80
var max_player_hp: int = 80

# Combat data
var energy: int = 3
var max_energy: int = 3
var player_shield: int = 0

# Run data
var gold: int = 0
var current_floor: int = 1

# Game status
var is_in_combat: bool = false

# Character selection and run setup
var selected_character: CharacterDataScript
var starting_deck: Array[CardData] = []


func start_new_run(character: CharacterDataScript = null) -> void:
    selected_character = character
    max_player_hp = character.max_hp if character != null else 80
    max_energy = character.max_energy if character != null else 3
    starting_deck = character.starting_deck.duplicate() if character != null else []
    player_hp = max_player_hp
    energy = max_energy
    player_shield = 0
    gold = 0
    current_floor = 1
    is_in_combat = false


func reset_energy() -> void:
    energy = max_energy


func take_damage(amount: int) -> void:
    player_hp = max(player_hp - amount, 0)


func heal(amount: int) -> void:
    player_hp = min(player_hp + amount, max_player_hp)


func add_gold(amount: int) -> void:
    gold += amount
