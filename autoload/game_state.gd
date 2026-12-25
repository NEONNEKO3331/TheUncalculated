extends Node

# Player data
var player_hp: int = 80
var max_player_hp: int = 80

# Combat data
var energy: int = 3
var max_energy: int = 3

# Run data
var gold: int = 0
var current_floor: int = 1

# Game status
var is_in_combat: bool = false


func start_new_run() -> void:
    player_hp = max_player_hp
    energy = max_energy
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
