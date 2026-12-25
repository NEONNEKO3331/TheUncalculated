extends Node

signal gold_changed(amount: int)

const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const ExpressionEvaluatorScript = preload("res://scripts/combat/expression_evaluator.gd")
const MapGeneratorScript = preload("res://scripts/roguelike/map_generator.gd")
const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")
const MapRunDataScript = preload("res://scripts/roguelike/map_run_data.gd")
const MINIMUM_RUN_DECK_SIZE: int = 5
const DECK_CARD_REMOVAL_COST: int = 20
const EPIC_RARITY_ID: int = 3

# Player data
var player_hp: int = 80
var max_player_hp: int = 80

# Combat data
var energy: int = 3
var max_energy: int = 3
var player_shield: int = 0

# Run data
var gold: int = 0:
    set(value):
        if gold == value:
            return
        gold = value
        gold_changed.emit(gold)
var current_floor: int = 1
var current_enemy_rank: String = "normal"
var pending_reward_gold: int = 0
var pending_reward_cards: Array[CardData] = []
var has_pending_card_reward: bool = false
var map_run: MapRunDataScript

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
    map_run = null
    _clear_pending_card_reward()


func begin_map_run(seed_value: int = -1) -> bool:
    if selected_character == null:
        push_error("A character must be selected before generating a run map.")
        return false
    map_run = MapGeneratorScript.new().generate(seed_value)
    if map_run == null or map_run.nodes.is_empty():
        push_error("The roguelike map could not be generated.")
        map_run = null
        return false
    return true


func select_map_node(node_id: String) -> bool:
    if map_run == null or not map_run.can_select_node(node_id):
        return false
    var map_node := map_run.get_node_by_id(node_id)
    if map_node == null:
        return false
    map_node.is_visited = true
    map_run.active_node_id = node_id
    current_floor = map_node.floor_index + 1
    match map_node.node_type:
        MapNodeDataScript.NodeType.NORMAL_BATTLE:
            current_enemy_rank = "normal"
        MapNodeDataScript.NodeType.ELITE_BATTLE:
            current_enemy_rank = "elite"
        MapNodeDataScript.NodeType.BOSS:
            current_enemy_rank = "boss"
    return true


func complete_active_map_node() -> bool:
    return map_run != null and map_run.complete_active_node()


func remove_run_deck_card_for_gold(index: int) -> bool:
    if gold < DECK_CARD_REMOVAL_COST or not can_remove_run_deck_card(index):
        return false
    if not spend_gold(DECK_CARD_REMOVAL_COST):
        return false
    if not remove_run_deck_card(index):
        add_gold(DECK_CARD_REMOVAL_COST)
        push_error("The selected card could not be removed after charging Gold.")
        return false
    return true


func buy_run_deck_card(card_data: CardData, cost: int) -> bool:
    if card_data == null or cost <= 0 or gold < cost:
        return false
    var purchased_card := card_data.duplicate(true) as CardData
    if purchased_card == null:
        push_error("Could not create a per-run copy of the purchased card.")
        return false
    if not spend_gold(cost):
        return false
    run_deck.append(purchased_card)
    return true


func spend_gold(amount: int) -> bool:
    if amount < 0 or amount > gold:
        return false
    gold -= amount
    return true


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
    if map_run != null and not map_run.complete_active_node():
        push_error("The battle map node could not be completed after claiming its reward.")
        return false
    run_deck.append(reward_card)
    _clear_pending_card_reward()
    return true


func skip_battle_card_reward() -> bool:
    if not has_pending_card_reward:
        return false
    if map_run != null and not map_run.complete_active_node():
        push_error("The battle map node could not be completed after skipping its reward.")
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
    var cost := get_run_deck_card_upgrade_cost(index)
    if cost < 0 or gold < cost:
        return false
    var upgraded_card: CardData = run_deck[index].create_upgraded_copy()
    if upgraded_card == null:
        return false
    if not spend_gold(cost):
        return false
    run_deck[index] = upgraded_card
    return true


func get_run_deck_card_upgrade_cost(index: int) -> int:
    if not can_upgrade_run_deck_card(index):
        return -1
    match run_deck[index].rarity:
        CardData.Rarity.COMMON:
            return 20
        CardData.Rarity.RARE:
            return 25
        EPIC_RARITY_ID:
            return 40
        CardData.Rarity.SPECIAL:
            return 60
    return -1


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
