extends RefCounted

const BattleRewardDataScript = preload("res://scripts/rewards/battle_reward_data.gd")
const CardDatabaseScript = preload("res://scripts/cards/card_database.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")


func generate(
	reward_data: BattleRewardDataScript,
	card_database: CardDatabaseScript,
	character_id: String,
	rng: RandomNumberGenerator
) -> Dictionary:
	var validation_error := _validate_config(reward_data, card_database, character_id, rng)
	if not validation_error.is_empty():
		return _failure(validation_error)

	var character_cards: Array[CardData] = card_database.get_cards_for_character(character_id)
	var special_cards: Array[CardData] = []
	var reward_pool: Array[CardData] = []
	for card in character_cards:
		if card.rarity == CardDataScript.Rarity.SPECIAL:
			special_cards.append(card)
		if (
			card.rarity >= reward_data.minimum_card_rarity
			and card.rarity <= reward_data.maximum_card_rarity
		):
			reward_pool.append(card)

	if special_cards.size() < reward_data.guaranteed_special_cards:
		return _failure("The character card pool does not contain enough Special reward cards.")

	var offers: Array[CardData] = []
	for _index in range(reward_data.guaranteed_special_cards):
		var special_index := rng.randi_range(0, special_cards.size() - 1)
		var special_card: CardData = special_cards.pop_at(special_index)
		offers.append(special_card)
		_remove_card_by_id(reward_pool, special_card.card_id)

	var remaining_choices := reward_data.card_choice_count - offers.size()
	if reward_pool.size() < remaining_choices:
		return _failure("The character card pool does not contain enough distinct reward cards.")

	for _index in range(remaining_choices):
		var card_index := rng.randi_range(0, reward_pool.size() - 1)
		var reward_card: CardData = reward_pool.pop_at(card_index)
		offers.append(reward_card)

	return {
		"success": true,
		"error": "",
		"gold": rng.randi_range(reward_data.minimum_gold, reward_data.maximum_gold),
		"cards": offers
	}


func _validate_config(
	reward_data: BattleRewardDataScript,
	card_database: CardDatabaseScript,
	character_id: String,
	rng: RandomNumberGenerator
) -> String:
	if reward_data == null:
		return "Battle reward data is missing."
	if card_database == null or character_id.is_empty() or rng == null:
		return "Battle reward generation requires a card database, character ID, and random generator."
	if reward_data.minimum_gold < 0 or reward_data.maximum_gold < reward_data.minimum_gold:
		return "Battle reward Gold range is invalid."
	if (
		reward_data.minimum_card_rarity < CardDataScript.Rarity.COMMON
		or reward_data.maximum_card_rarity > CardDataScript.Rarity.SPECIAL
		or reward_data.minimum_card_rarity > reward_data.maximum_card_rarity
	):
		return "Battle reward card rarity range is invalid."
	if (
		reward_data.card_choice_count < 1
		or reward_data.guaranteed_special_cards < 0
		or reward_data.guaranteed_special_cards > reward_data.card_choice_count
		or reward_data.card_choice_count != 3
	):
		return "Battle rewards must offer exactly three cards with a valid Special guarantee."
	return ""


func _remove_card_by_id(cards: Array[CardData], card_id: String) -> void:
	for index in range(cards.size() - 1, -1, -1):
		if cards[index].card_id == card_id:
			cards.remove_at(index)


func _failure(message: String) -> Dictionary:
	return {
		"success": false,
		"error": message,
		"gold": 0,
		"cards": []
	}
