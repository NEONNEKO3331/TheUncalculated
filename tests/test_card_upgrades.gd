extends SceneTree

const CardDataScript = preload("res://scripts/cards/card_data.gd")
const GameStateScript = preload("res://autoload/game_state.gd")
const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const CTHUGHA_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")
const CTHULHU_CHARACTER = preload("res://resources/characters/cthulhu_girl.tres")
const NUMBER_ONE_CARD = preload("res://resources/cards/number_1.tres")
const NUMBER_TWO_CARD = preload("res://resources/cards/number_2.tres")
const NUMBER_THREE_CARD = preload("res://resources/cards/number_3.tres")
const NUMBER_FOUR_CARD = preload("res://resources/cards/number_4.tres")
const NUMBER_FIVE_CARD = preload("res://resources/cards/number_5.tres")
const OPERATOR_CARD = preload("res://resources/cards/operator_add.tres")
const DOUBLE_RESULT_CARD = preload("res://resources/cards/special_double_result.tres")
const EPIC_TRIPLE_RESULT_CARD = preload("res://resources/cards/epic_triple_result.tres")
const BURN_SKILL = preload("res://resources/cards/skill_cthugha_burn.tres")
const VULNERABLE_SKILL = preload("res://resources/cards/skill_cthugha_vulnerable.tres")
const SHIELD_SKILL = preload("res://resources/cards/skill_cthulhu_shield.tres")
const FREEZE_SKILL = preload("res://resources/cards/skill_cthulhu_freeze.tres")

var failure_count: int = 0


func _initialize() -> void:
	_test_run_deck_upgrade()
	_test_run_deck_removal()
	_test_removal_preserves_a_valid_expression()
	_test_upgraded_card_effects()

	if failure_count == 0:
		print("Card upgrade tests passed.")
	quit(failure_count)


func _test_run_deck_upgrade() -> void:
	var game_state := GameStateScript.new() as GameStateScript
	var cthugha := CTHUGHA_CHARACTER as CharacterDataScript
	game_state.start_new_run(cthugha)

	var source_card := cthugha.starting_deck[0]
	var original_value := source_card.number_value
	_assert(game_state.run_deck.size() == cthugha.starting_deck.size(), "A run should copy the character's full starting deck.")
	_assert(game_state.run_deck[0] != source_card, "Run cards should not share mutable resources with character data.")
	_assert(game_state.run_deck[0] != game_state.run_deck[1], "Each copy of a repeated card should be independently upgradeable.")
	_assert(game_state.can_upgrade_run_deck_card(0), "Number cards should be upgradeable.")
	_assert(game_state.get_run_deck_card_upgrade_cost(0) == 20, "Common upgrades should cost 20 Gold.")
	_assert(not game_state.upgrade_run_deck_card(0), "An upgrade should be rejected when Gold is insufficient.")
	_assert(game_state.gold == 0, "A rejected upgrade should not spend Gold.")
	game_state.add_gold(20)
	_assert(game_state.upgrade_run_deck_card(0), "The selected run-deck card should upgrade.")
	_assert(game_state.gold == 0, "Upgrading a Common card should spend 20 Gold.")
	_assert(game_state.run_deck[0].is_upgraded, "An upgraded card should retain its upgrade state.")
	_assert(game_state.run_deck[0].number_value == original_value + 1, "Upgrading a number should add one.")
	_assert(game_state.run_deck[1].number_value == original_value, "Upgrading one copy should not change another.")
	_assert(source_card.number_value == original_value, "Upgrading a run card must not modify the shared card resource.")
	_assert(not game_state.can_upgrade_run_deck_card(0), "A card should not be upgradeable more than once.")
	_assert(not game_state.upgrade_run_deck_card(0), "A second upgrade attempt should be rejected.")
	_assert(not game_state.can_upgrade_run_deck_card(9), "Operator cards should not be upgradeable.")
	_assert(not game_state.can_upgrade_run_deck_card(-1), "Negative deck indices should be rejected.")

	var rare_card := NUMBER_ONE_CARD.duplicate(true) as CardDataScript
	rare_card.rarity = CardDataScript.Rarity.RARE
	var epic_card := NUMBER_ONE_CARD.duplicate(true) as CardDataScript
	epic_card.rarity = CardDataScript.Rarity.EPIC
	var special_card := NUMBER_ONE_CARD.duplicate(true) as CardDataScript
	special_card.rarity = CardDataScript.Rarity.SPECIAL
	game_state.run_deck.append_array([rare_card, epic_card, special_card])
	var rare_index := game_state.run_deck.size() - 3
	var epic_index := game_state.run_deck.size() - 2
	var special_index := game_state.run_deck.size() - 1
	_assert(game_state.get_run_deck_card_upgrade_cost(rare_index) == 25, "Rare upgrades should cost 25 Gold.")
	_assert(game_state.get_run_deck_card_upgrade_cost(epic_index) == 40, "Epic upgrades should cost 40 Gold.")
	_assert(game_state.get_run_deck_card_upgrade_cost(special_index) == 60, "Special upgrades should cost 60 Gold.")

	game_state.add_gold(125)
	_assert(game_state.upgrade_run_deck_card(rare_index), "A Rare card should upgrade when its cost is affordable.")
	_assert(game_state.gold == 100, "Upgrading a Rare card should spend 25 Gold.")
	_assert(game_state.upgrade_run_deck_card(epic_index), "An Epic card should upgrade when its cost is affordable.")
	_assert(game_state.gold == 60, "Upgrading an Epic card should spend 40 Gold.")
	_assert(game_state.upgrade_run_deck_card(special_index), "A Special card should upgrade when its cost is affordable.")
	_assert(game_state.gold == 0, "Upgrading a Special card should spend 60 Gold.")

	game_state.start_new_run(CTHULHU_CHARACTER as CharacterDataScript)
	_assert(not game_state.run_deck[0].is_upgraded, "Starting a new run should discard upgrades from the previous run.")
	_assert(source_card.number_value == original_value, "Starting another run should leave character resources unchanged.")
	game_state.free()


func _test_run_deck_removal() -> void:
	var game_state := GameStateScript.new() as GameStateScript
	game_state.start_new_run(CTHULHU_CHARACTER as CharacterDataScript)
	var initial_deck_size := game_state.run_deck.size()
	var removed_card := game_state.run_deck[0]

	_assert(game_state.can_remove_run_deck_card(0), "A run card should be removable above the minimum deck size.")
	_assert(game_state.remove_run_deck_card(0), "The selected card should be removed from the run deck.")
	_assert(game_state.run_deck.size() == initial_deck_size - 1, "Removing a card should reduce the deck size.")
	_assert(not game_state.run_deck.has(removed_card), "The removed card should no longer be in the run deck.")

	var removals_needed := game_state.run_deck.size() - GameStateScript.MINIMUM_RUN_DECK_SIZE
	for _index in range(removals_needed):
		var removable_index := -1
		for card_index in range(game_state.run_deck.size()):
			if game_state.can_remove_run_deck_card(card_index):
				removable_index = card_index
				break
		_assert(removable_index >= 0, "The deck should allow enough safe removals to reach its minimum size.")
		if removable_index >= 0:
			_assert(
				game_state.remove_run_deck_card(removable_index),
				"Cards should remain removable until the minimum deck size is reached."
			)
	_assert(
		game_state.run_deck.size() == GameStateScript.MINIMUM_RUN_DECK_SIZE,
		"The run deck should stop at the minimum size."
	)
	_assert(not game_state.can_remove_run_deck_card(0), "Cards should not be removable at the minimum deck size.")
	_assert(not game_state.remove_run_deck_card(0), "The removal API should enforce the minimum deck size.")
	_assert(not game_state.can_remove_run_deck_card(game_state.run_deck.size()), "Out-of-range card indices should be rejected.")
	game_state.free()


func _test_removal_preserves_a_valid_expression() -> void:
	var game_state := GameStateScript.new() as GameStateScript
	game_state.run_deck.append(NUMBER_ONE_CARD.duplicate(true) as CardDataScript)
	game_state.run_deck.append(OPERATOR_CARD.duplicate(true) as CardDataScript)
	game_state.run_deck.append(NUMBER_TWO_CARD.duplicate(true) as CardDataScript)
	game_state.run_deck.append(NUMBER_THREE_CARD.duplicate(true) as CardDataScript)
	game_state.run_deck.append(NUMBER_FOUR_CARD.duplicate(true) as CardDataScript)
	game_state.run_deck.append(NUMBER_FIVE_CARD.duplicate(true) as CardDataScript)

	_assert(not game_state.can_remove_run_deck_card(1), "The only operator should not be removable.")
	_assert(game_state.can_remove_run_deck_card(3), "A number should be removable while a valid expression remains.")
	game_state.free()


func _test_upgraded_card_effects() -> void:
	var upgraded_double: CardDataScript = DOUBLE_RESULT_CARD.create_upgraded_copy()
	_assert(upgraded_double != null, "The result modifier should be upgradeable.")
	if upgraded_double != null:
		_assert(upgraded_double.result_multiplier == 3, "Upgrading Double Result should increase its multiplier to three.")
		_assert(upgraded_double.get_display_description().contains("3"), "The upgraded modifier description should show its new multiplier.")
	var upgraded_triple: CardDataScript = EPIC_TRIPLE_RESULT_CARD.create_upgraded_copy()
	_assert(upgraded_triple != null, "The Epic result modifier should be upgradeable.")
	if upgraded_triple != null:
		_assert(upgraded_triple.result_multiplier == 4, "Upgrading Triple Result should increase its multiplier to four.")
		_assert(
			EPIC_TRIPLE_RESULT_CARD.result_multiplier == 3,
			"Upgrading Triple Result should leave the shared card unchanged."
		)

	var upgraded_burn: CardDataScript = BURN_SKILL.create_upgraded_copy()
	_assert(upgraded_burn != null, "Burn should be upgradeable.")
	if upgraded_burn != null:
		_assert(upgraded_burn.skill_value == 3, "Upgraded Burn should apply one additional stack.")
		_assert(upgraded_burn.get_display_description().contains("3 Burn"), "The upgraded Burn description should show its new value.")

	var upgraded_vulnerable: CardDataScript = VULNERABLE_SKILL.create_upgraded_copy()
	_assert(upgraded_vulnerable != null, "Vulnerable should be upgradeable.")
	if upgraded_vulnerable != null:
		_assert(upgraded_vulnerable.skill_duration == 3, "Upgraded Vulnerable should last one additional turn.")
		_assert(upgraded_vulnerable.get_display_description().contains("3 turns"), "The upgraded Vulnerable description should show its duration.")

	var upgraded_shield: CardDataScript = SHIELD_SKILL.create_upgraded_copy()
	_assert(upgraded_shield != null, "Shield should be upgradeable.")
	if upgraded_shield != null:
		_assert(upgraded_shield.skill_value == 6, "Upgraded Shield should grant one additional Shield.")
		_assert(upgraded_shield.get_display_description().contains("6 Shield"), "The upgraded Shield description should show its new value.")

	var upgraded_freeze: CardDataScript = FREEZE_SKILL.create_upgraded_copy()
	_assert(upgraded_freeze != null, "Freeze should be upgradeable.")
	if upgraded_freeze != null:
		_assert(upgraded_freeze.energy_cost == 1, "Upgraded Freeze should cost one less Energy.")
		_assert(upgraded_freeze.get_display_description().contains("1 Energy"), "The upgraded Freeze description should show its new cost.")

	_assert(OPERATOR_CARD.create_upgraded_copy() == null, "Operators should not produce upgraded copies.")
	_assert(not DOUBLE_RESULT_CARD.is_upgraded, "Creating an upgraded copy should leave the original card unchanged.")


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
