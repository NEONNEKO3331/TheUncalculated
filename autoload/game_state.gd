extends Node

const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const ExpressionEvaluatorScript = preload("res://scripts/combat/expression_evaluator.gd")
const MINIMUM_RUN_DECK_SIZE: int = 5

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
var current_enemy_rank: String = "normal"
var pending_reward_gold: int = 0
var pending_reward_cards: Array[CardData] = []
var has_pending_card_reward: bool = false

# Game status
var is_in_combat: bool = false

# Character selection and run setup
var selected_character: CharacterDataScript
var run_deck: Array[CardData] = []


func start_new_run(character: CharacterDataScript = null) -> void:
    selected_character = character
    max_player_hp = character.max_hp if character != null else 80
    max_energy = character.max_energy if character != null else 3
    run_deck.clear()
    if character != null:
        for card_data in character.starting_deck:
            run_deck.append(card_data.duplicate(true) as CardData)
    player_hp = max_player_hp
    energy = max_energy
    player_shield = 0
    gold = 0
    current_floor = 1
    is_in_combat = false
    current_enemy_rank = "normal"
    _clear_pending_card_reward()


func prepare_battle_reward(reward_gold: int, reward_cards: Array[CardData]) -> bool:
    if has_pending_card_reward:
        push_error("A battle card reward is already pending.")
        return false
    if reward_gold < 0 or reward_cards.size() != 3:
        push_error("Battle rewards require non-negative Gold and exactly three card choices.")
        return false
    var seen_card_ids: Dictionary = {}
    for card_data in reward_cards:
        if card_data == null or card_data.card_id.is_empty() or seen_card_ids.has(card_data.card_id):
            push_error("Battle reward choices must contain three distinct, identified cards.")
            return false
        seen_card_ids[card_data.card_id] = true
    pending_reward_gold = reward_gold
    pending_reward_cards = reward_cards.duplicate()
    has_pending_card_reward = true
    add_gold(reward_gold)
    return true


func claim_battle_reward_card(index: int) -> bool:
    if not has_pending_card_reward or index < 0 or index >= pending_reward_cards.size():
        return false
    var reward_card := pending_reward_cards[index].duplicate(true) as CardData
    if reward_card == null:
        push_error("Could not create a per-run copy of the reward card.")
        return false
    run_deck.append(reward_card)
    _clear_pending_card_reward()
    return true


func skip_battle_card_reward() -> bool:
    if not has_pending_card_reward:
        return false
    _clear_pending_card_reward()
    return true


func _clear_pending_card_reward() -> void:
    pending_reward_gold = 0
    pending_reward_cards.clear()
    has_pending_card_reward = false


func can_upgrade_run_deck_card(index: int) -> bool:
    if index < 0 or index >= run_deck.size():
        return false
    var card_data := run_deck[index]
    return card_data != null and card_data.can_be_upgraded()


func upgrade_run_deck_card(index: int) -> bool:
    if not can_upgrade_run_deck_card(index):
        return false
    var upgraded_card: CardData = run_deck[index].create_upgraded_copy()
    if upgraded_card == null:
        return false
    run_deck[index] = upgraded_card
    return true


func can_remove_run_deck_card(index: int) -> bool:
    if index < 0 or index >= run_deck.size() or run_deck.size() <= MINIMUM_RUN_DECK_SIZE:
        return false
    var remaining_deck: Array[CardData] = run_deck.duplicate()
    remaining_deck.remove_at(index)
    return ExpressionEvaluatorScript.can_form_expression(remaining_deck)


func remove_run_deck_card(index: int) -> bool:
    if not can_remove_run_deck_card(index):
        return false
    run_deck.remove_at(index)
    return true


func reset_energy() -> void:
    energy = max_energy


func take_damage(amount: int) -> void:
    player_hp = max(player_hp - amount, 0)


func heal(amount: int) -> void:
    player_hp = min(player_hp + amount, max_player_hp)


func add_gold(amount: int) -> void:
    gold += amount
