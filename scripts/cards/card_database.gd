extends Resource
class_name CardDatabase

@export var cards: Array[CardData] = []


func get_card_by_id(card_id: String) -> CardData:
	for card in cards:
		if card.card_id == card_id:
			return card
	return null


func get_cards_by_rarity(rarity: int) -> Array[CardData]:
	var matching_cards: Array[CardData] = []
	for card in cards:
		if card.rarity == rarity:
			matching_cards.append(card)
	return matching_cards


func get_cards_for_character(character_id: String) -> Array[CardData]:
	var available_cards: Array[CardData] = []
	for card in cards:
		if card.character_id.is_empty() or card.character_id == character_id:
			available_cards.append(card)
	return available_cards


func validate() -> bool:
	if cards.is_empty():
		push_error("A card database must contain at least one card.")
		return false

	var seen_ids: Dictionary = {}
	for card in cards:
		if card == null or card.card_id.is_empty():
			push_error("Every database card must have a non-empty card ID.")
			return false
		if seen_ids.has(card.card_id):
			push_error("Card database contains duplicate card ID: %s." % card.card_id)
			return false
		seen_ids[card.card_id] = true
	return true
