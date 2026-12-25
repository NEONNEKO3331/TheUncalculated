extends Node

const CardUpgradeScene = preload("res://scenes/deck_upgrade/deck_upgrade.tscn")
const CTHUGHA_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")

var failure_count: int = 0


func _ready() -> void:
	await _run_tests()


func _run_tests() -> void:
	GameState.start_new_run(CTHUGHA_CHARACTER)
	GameState.add_gold(40)
	var upgrade_screen := CardUpgradeScene.instantiate() as Control
	get_tree().root.call_deferred("add_child", upgrade_screen)
	await get_tree().process_frame

	var deck_cards := upgrade_screen.get("deck_cards") as HBoxContainer
	var upgrade_button := upgrade_screen.get("upgrade_button") as Button
	var remove_button := upgrade_screen.get("remove_button") as Button
	_assert(deck_cards.get_child_count() == 17, "The screen should show the complete run deck.")
	_assert(upgrade_button.disabled, "Upgrading should require a selected card.")
	_assert(remove_button.disabled, "Removing should require a selected card.")

	var first_card := deck_cards.get_child(0) as GameCard
	first_card.is_selected = true
	upgrade_screen.call("_on_card_clicked", first_card, 0)
	_assert(not upgrade_button.disabled, "Selecting an eligible card should enable upgrading.")
	_assert(upgrade_button.text == "UPGRADE · 20 GOLD", "The UI should show the selected card's upgrade price.")
	_assert(not remove_button.disabled, "Selecting a card should enable removal above the minimum deck size.")
	upgrade_screen.call("_on_upgrade_pressed")

	_assert(GameState.gold == 20, "Upgrading a Common card should cost 20 Gold.")
	_assert(GameState.run_deck[0].is_upgraded, "The selected run-deck card should be upgraded.")
	_assert(GameState.run_deck[0].number_value == 2, "The selected number should gain one.")
	_assert(upgrade_button.disabled, "A new selection should be required after upgrading.")
	_assert(
		(upgrade_screen.get("message_label") as Label).text.contains("upgraded"),
		"The screen should confirm a successful upgrade."
	)
	var upgraded_card := deck_cards.get_child(0) as GameCard
	var name_label := upgraded_card.get_node("MarginContainer/VBoxContainer/CardName") as Label
	_assert(name_label.text.ends_with("+"), "The upgraded card should have a visible marker.")

	var operator_card := deck_cards.get_child(9) as GameCard
	operator_card.is_selected = true
	upgrade_screen.call("_on_card_clicked", operator_card, 9)
	_assert(upgrade_button.disabled, "Selecting an operator should not enable upgrading.")
	_assert(not remove_button.disabled, "An operator can still be removed.")
	var removed_card: CardData = GameState.run_deck[9]
	upgrade_screen.call("_on_remove_pressed")
	_assert(GameState.run_deck.size() == 16, "Removing a card should shrink the run deck.")
	_assert(GameState.gold == 0, "Removing a card should cost 20 Gold.")
	_assert(not GameState.run_deck.has(removed_card), "The selected card should leave the run deck.")
	_assert(deck_cards.get_child_count() == 16, "The screen should refresh after removing a card.")

	var removals_needed := GameState.run_deck.size() - GameState.MINIMUM_RUN_DECK_SIZE
	for _index in range(removals_needed):
		var removable_index := -1
		for card_index in range(GameState.run_deck.size()):
			if GameState.can_remove_run_deck_card(card_index):
				removable_index = card_index
				break
		_assert(removable_index >= 0, "The manager should find safe removals while above the minimum size.")
		if removable_index >= 0:
			_assert(
				GameState.remove_run_deck_card(removable_index),
				"The run deck should shrink until it reaches the minimum size."
			)
	upgrade_screen.call("_rebuild_cards")
	_assert(deck_cards.get_child_count() == GameState.MINIMUM_RUN_DECK_SIZE, "The screen should show the minimum-size deck.")
	var minimum_deck_card := deck_cards.get_child(0) as GameCard
	minimum_deck_card.is_selected = true
	upgrade_screen.call("_on_card_clicked", minimum_deck_card, 0)
	_assert(remove_button.disabled, "The deck manager must enforce the five-card minimum.")

	upgrade_screen.queue_free()
	await get_tree().process_frame
	if failure_count == 0:
		print("Card upgrade UI tests passed.")
	get_tree().quit(failure_count)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
