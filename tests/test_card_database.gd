extends SceneTree

const CardDatabaseScript = preload("res://scripts/cards/card_database.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")
const CARD_DATABASE = preload("res://resources/cards/card_database.tres")

var failure_count: int = 0


func _initialize() -> void:
	_test_database_resource()
	_test_lookup_and_rarity_filter()

	if failure_count == 0:
		print("Card database tests passed.")
	quit(failure_count)


func _test_database_resource() -> void:
	var database := CARD_DATABASE as CardDatabaseScript
	_assert(database.validate(), "The card database resource should be valid.")
	_assert(database.cards.size() == 8, "The database should include all current card resources.")
	_assert(
		database.get_cards_by_rarity(CardDataScript.Rarity.COMMON).size() == 8,
		"Existing starter cards should default to common rarity."
	)


func _test_lookup_and_rarity_filter() -> void:
	var database := CardDatabaseScript.new() as CardDatabaseScript
	var common_card := _make_card("common_card", CardDataScript.Rarity.COMMON)
	var rare_card := _make_card("rare_card", CardDataScript.Rarity.RARE)
	var special_card := _make_card("special_card", CardDataScript.Rarity.SPECIAL)
	database.cards = [common_card, rare_card, special_card]

	_assert(database.get_card_by_id("rare_card") == rare_card, "Card lookup should return the matching resource.")
	_assert(
		database.get_cards_by_rarity(CardDataScript.Rarity.RARE) == [rare_card],
		"Rarity filtering should return only matching cards."
	)
	_assert(
		database.get_cards_by_rarity(CardDataScript.Rarity.SPECIAL) == [special_card],
		"Special cards should be filterable from the database."
	)


func _make_card(card_id: String, rarity: int) -> CardDataScript:
	var card := CardDataScript.new() as CardDataScript
	card.card_id = card_id
	card.card_name = card_id
	card.rarity = rarity
	return card


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
