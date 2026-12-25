extends SceneTree

const CardDatabaseScript = preload("res://scripts/cards/card_database.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")
const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const ExpressionEvaluatorScript = preload("res://scripts/combat/expression_evaluator.gd")
const CARD_DATABASE = preload("res://resources/cards/card_database.tres")
const CTHUGHA_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")
const CTHULHU_CHARACTER = preload("res://resources/characters/cthulhu_girl.tres")
const EPIC_RARITY_ID: int = 3

var failure_count: int = 0


func _initialize() -> void:
	_test_database_resource()
	_test_lookup_and_rarity_filter()
	_test_rare_card_content()
	_test_character_skill_pools()

	if failure_count == 0:
		print("Card database tests passed.")
	quit(failure_count)


func _test_database_resource() -> void:
	var database := CARD_DATABASE as CardDatabaseScript
	_assert(database.validate(), "The card database resource should be valid.")
	_assert(database.cards.size() == 20, "The database should include all current card resources.")
	_assert(
		database.get_cards_by_rarity(CardDataScript.Rarity.COMMON).size() == 12,
		"Common cards should include the starter cards and four skill cards."
	)
	_assert(
		database.get_cards_by_rarity(CardDataScript.Rarity.RARE).size() == 6,
		"The database should include six rare cards."
	)
	_assert(database.get_cards_by_rarity(CardDataScript.Rarity.SPECIAL).size() == 1,
		"The database should include one special card."
	)
	_assert(database.get_cards_by_rarity(EPIC_RARITY_ID).size() == 1,
		"The database should include one Epic card for the shop pool."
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


func _test_rare_card_content() -> void:
	var database := CARD_DATABASE as CardDatabaseScript
	var number_eight := database.get_card_by_id("number_8")
	var number_two := database.get_card_by_id("number_2")
	var divide := database.get_card_by_id("operator_divide")
	_assert(number_eight != null and divide != null, "Rare number and division cards should be discoverable.")
	if number_eight == null or number_two == null or divide == null:
		return

	var valid_expression: Array[CardDataScript] = [number_eight, divide, number_two]
	_assert(
		ExpressionEvaluatorScript.evaluate(valid_expression)["valid"],
		"The rare division card should form a valid integer expression."
	)

	var number_five := database.get_card_by_id("number_5")
	if number_five == null:
		_assert(false, "The common number five card should be discoverable.")
		return
	var invalid_expression: Array[CardDataScript] = [number_five, divide, number_two]
	_assert(
		not ExpressionEvaluatorScript.evaluate(invalid_expression)["valid"],
		"Rare division should reject non-integer results."
	)
	var double_result := database.get_card_by_id("special_double_result")
	_assert(double_result != null, "The special result modifier should be discoverable.")
	if double_result == null:
		return
	var doubled_expression: Array[CardDataScript] = [
		number_eight,
		database.get_card_by_id("operator_add"),
		number_two,
		double_result
	]
	var doubled_result: Dictionary = ExpressionEvaluatorScript.evaluate(doubled_expression)
	_assert(
		doubled_result["valid"] and doubled_result["value"] == 20,
		"The special card should double the evaluated expression result."
	)
	var triple_result := database.get_card_by_id("epic_triple_result")
	_assert(
		triple_result != null and triple_result.rarity == EPIC_RARITY_ID,
		"The Epic Triple Result modifier should be discoverable in the Epic rarity pool."
	)
	if triple_result == null:
		return
	var tripled_expression: Array[CardDataScript] = [
		database.get_card_by_id("number_1"),
		database.get_card_by_id("operator_add"),
		database.get_card_by_id("number_2"),
		triple_result
	]
	var tripled_result: Dictionary = ExpressionEvaluatorScript.evaluate(tripled_expression)
	_assert(
		tripled_result["valid"] and tripled_result["value"] == 9,
		"The Epic modifier should triple the evaluated expression result."
	)


func _test_character_skill_pools() -> void:
	var database := CARD_DATABASE as CardDatabaseScript
	var cthugha_cards := database.get_cards_for_character("cthugha_girl")
	var cthulhu_cards := database.get_cards_for_character("cthulhu_girl")
	var cthugha_burn := database.get_card_by_id("skill_cthugha_burn")
	var cthugha_vulnerable := database.get_card_by_id("skill_cthugha_vulnerable")
	var cthulhu_shield := database.get_card_by_id("skill_cthulhu_shield")
	var cthulhu_freeze := database.get_card_by_id("skill_cthulhu_freeze")
	_assert(
		cthugha_burn != null and cthugha_cards.has(cthugha_burn),
		"Cthugha should have access to her Burn skill."
	)
	_assert(
		cthugha_vulnerable != null and cthugha_cards.has(cthugha_vulnerable),
		"Cthugha should have access to her Vulnerable skill."
	)
	_assert(
		cthulhu_shield != null and cthulhu_cards.has(cthulhu_shield),
		"Cthulhu should have access to her Shield skill."
	)
	_assert(
		cthulhu_freeze != null and cthulhu_cards.has(cthulhu_freeze),
		"Cthulhu should have access to her Freeze skill."
	)
	_assert(
		_cards_exclude(cthulhu_cards, cthugha_burn, cthugha_vulnerable),
		"Cthulhu must not have access to Cthugha's skills."
	)
	_assert(
		_cards_exclude(cthugha_cards, cthulhu_shield, cthulhu_freeze),
		"Cthugha must not have access to Cthulhu's skills."
	)
	var cthugha_character := CTHUGHA_CHARACTER as CharacterDataScript
	var cthulhu_character := CTHULHU_CHARACTER as CharacterDataScript
	_assert(
		cthugha_character.starting_deck.size() == 17
		and cthulhu_character.starting_deck.size() == 17,
		"Each character's starter deck should contain their two unique skills."
	)


func _cards_exclude(
	cards: Array[CardDataScript],
	first_excluded: CardDataScript,
	second_excluded: CardDataScript
) -> bool:
	return not cards.has(first_excluded) and not cards.has(second_excluded)


func _make_card(card_id: String, rarity: int) -> CardDataScript:
	var card := CardDataScript.new() as CardDataScript
	card.card_id = card_id
	card.card_name = card_id
	card.set("rarity", rarity)
	return card


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
