extends RefCounted
class_name CombatTurnManager

const DEFAULT_HAND_SIZE: int = 5
const DEFAULT_HAND_LIMIT: int = 10
const MAX_RETAINED_CARDS: int = 2

var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []
var exhaust_pile: Array[CardData] = []
var hand: Array[CardData] = []


func initialize(deck: Array, starting_hand_size: int = DEFAULT_HAND_SIZE) -> bool:
	draw_pile.clear()
	discard_pile.clear()
	exhaust_pile.clear()
	hand.clear()
	if deck.is_empty():
		push_error("A combat deck must contain at least one card.")
		return false

	for item in deck:
		var card_data := item as CardData
		if card_data == null:
			push_error("A combat deck contains an invalid card resource.")
			return false
		draw_pile.append(card_data)

	draw_pile.shuffle()
	draw_to_hand(starting_hand_size)
	return true


func draw_to_hand(
	target_hand_size: int = DEFAULT_HAND_SIZE,
	hand_limit: int = DEFAULT_HAND_LIMIT
) -> int:
	var starting_size := hand.size()
	var effective_limit := maxi(hand_limit, 0)
	var target_size := mini(maxi(target_hand_size, 0), effective_limit)
	while hand.size() < target_size:
		if draw_pile.is_empty() and not _recycle_discard_pile():
			break
		hand.append(draw_pile.pop_back())
	return hand.size() - starting_size


func discard_hand_indices(indices: Array[int]) -> bool:
	return _move_hand_indices_to_pile(indices, discard_pile)


func exhaust_hand_indices(indices: Array[int]) -> bool:
	return _move_hand_indices_to_pile(indices, exhaust_pile)


func _move_hand_indices_to_pile(indices: Array[int], target_pile: Array[CardData]) -> bool:
	if not _are_valid_unique_indices(indices, hand.size()):
		return false

	var sorted_indices := indices.duplicate()
	sorted_indices.sort()
	sorted_indices.reverse()
	for index in sorted_indices:
		target_pile.append(hand[index])
		hand.remove_at(index)
	return true


func end_player_turn(
	retained_indices: Array[int],
	max_retained: int = MAX_RETAINED_CARDS
) -> bool:
	if retained_indices.size() > max_retained:
		return false
	if not _are_valid_unique_indices(retained_indices, hand.size()):
		return false

	var retained_lookup: Dictionary = {}
	for index in retained_indices:
		retained_lookup[index] = true

	var cards_to_discard: Array[int] = []
	var retained_cards: Array[CardData] = []
	for index in range(hand.size()):
		if retained_lookup.has(index):
			retained_cards.append(hand[index])
		else:
			cards_to_discard.append(index)

	if not discard_hand_indices(cards_to_discard):
		return false
	hand = retained_cards
	return true


func set_hand_order(cards: Array[CardData]) -> bool:
	if cards.size() != hand.size():
		return false
	var remaining := hand.duplicate()
	var ordered: Array[CardData] = []
	for card_data in cards:
		var card_index := remaining.find(card_data)
		if card_index < 0:
			return false
		ordered.append(remaining[card_index])
		remaining.remove_at(card_index)
	hand = ordered
	return true


func _recycle_discard_pile() -> bool:
	if discard_pile.is_empty():
		return false
	draw_pile.append_array(discard_pile)
	discard_pile.clear()
	draw_pile.shuffle()
	return true


func _are_valid_unique_indices(indices: Array[int], array_size: int) -> bool:
	var seen: Dictionary = {}
	for index in indices:
		if index < 0 or index >= array_size or seen.has(index):
			return false
		seen[index] = true
	return true
