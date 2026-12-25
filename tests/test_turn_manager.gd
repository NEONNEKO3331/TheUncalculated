extends SceneTree

const CardDataScript = preload("res://scripts/cards/card_data.gd")
const TurnManagerScript = preload("res://scripts/combat/turn_manager.gd")

var failure_count: int = 0


func _initialize() -> void:
	_test_initial_draw_and_end_turn_retention()
	_test_discard_reshuffle_and_hand_limit()
	_test_exhausted_cards_do_not_recycle()
	_test_invalid_retention_does_not_change_hand()

	if failure_count == 0:
		print("Turn manager tests passed.")
	quit(failure_count)


func _test_initial_draw_and_end_turn_retention() -> void:
	var manager := TurnManagerScript.new() as TurnManagerScript
	_assert(manager.initialize(_make_deck(15)), "A valid deck should initialize.")
	_assert(manager.hand.size() == 5, "The initial hand should contain five cards.")
	_assert(manager.draw_pile.size() == 10, "The remaining cards should stay in the draw pile.")

	_assert(manager.end_player_turn([1, 3]), "Two chosen cards should be retained.")
	_assert(manager.hand.size() == 2, "Only retained cards should remain in hand.")
	_assert(manager.discard_pile.size() == 3, "Every other card in hand should be discarded.")
	_assert(manager.draw_to_hand() == 3, "The next turn should draw until the hand has five cards.")
	_assert(manager.hand.size() == 5, "The refilled hand should contain five cards.")


func _test_discard_reshuffle_and_hand_limit() -> void:
	var manager := TurnManagerScript.new() as TurnManagerScript
	_assert(manager.initialize(_make_deck(5)), "A five-card deck should initialize.")
	_assert(manager.discard_hand_indices([0, 1, 2, 3, 4]), "All hand cards should be discardable.")
	_assert(manager.draw_to_hand(5, 10) == 5, "The discard pile should be shuffled back when needed.")
	_assert(manager.draw_pile.is_empty(), "All recycled cards should be drawn.")
	_assert(manager.discard_pile.is_empty(), "Recycled cards should leave the discard pile.")

	var larger_manager := TurnManagerScript.new() as TurnManagerScript
	_assert(larger_manager.initialize(_make_deck(15)), "A larger deck should initialize.")
	_assert(larger_manager.draw_to_hand(15, 10) == 5, "Drawing should respect the ten-card hand limit.")
	_assert(larger_manager.hand.size() == 10, "The hand must never exceed its limit.")


func _test_invalid_retention_does_not_change_hand() -> void:
	var manager := TurnManagerScript.new() as TurnManagerScript
	manager.initialize(_make_deck(8))
	var original_hand := manager.hand.duplicate()
	_assert(not manager.end_player_turn([0, 0]), "Duplicate retained indices should be rejected.")
	_assert(not manager.end_player_turn([0, 1, 2]), "More than two retained cards should be rejected.")
	_assert(manager.hand == original_hand, "Invalid retention must not mutate the hand.")


func _test_exhausted_cards_do_not_recycle() -> void:
	var manager := TurnManagerScript.new() as TurnManagerScript
	_assert(manager.initialize(_make_deck(5)), "An exhaust test deck should initialize.")
	var exhausted_card := manager.hand[0]
	_assert(manager.exhaust_hand_indices([0]), "A hand card should be exhaustible.")
	_assert(manager.exhaust_pile == [exhausted_card], "Exhausted cards should enter the exhaust pile.")
	_assert(manager.discard_hand_indices([0, 1, 2, 3]), "Remaining cards should be discardable.")
	manager.draw_to_hand(5)
	_assert(manager.hand.size() == 4, "Exhausted cards should not return when the discard pile is recycled.")
	_assert(not manager.hand.has(exhausted_card), "The exhausted card must remain out of circulation.")


func _make_deck(card_count: int) -> Array:
	var deck: Array = []
	for index in range(card_count):
		var card := CardDataScript.new() as CardData
		card.card_id = "test_%d" % index
		card.card_name = "Test %d" % index
		card.card_type = CardData.CardType.NUMBER
		card.number_value = index
		deck.append(card)
	return deck


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
