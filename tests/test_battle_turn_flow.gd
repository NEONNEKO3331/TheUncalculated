extends Node

const BattleScene = preload("res://scenes/battle/battle_scene.tscn")
const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")
const TurnManagerScript = preload("res://scripts/combat/turn_manager.gd")
const ExpressionEvaluatorScript = preload("res://scripts/combat/expression_evaluator.gd")
const STARTING_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")
const CTHULHU_CHARACTER = preload("res://resources/characters/cthulhu_girl.tres")
const NUMBER_CARD = preload("res://resources/cards/number_1.tres")
const OPERATOR_CARD = preload("res://resources/cards/operator_add.tres")
const DOUBLE_RESULT_CARD = preload("res://resources/cards/special_double_result.tres")

var failure_count: int = 0


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_unplayable_hand_draws_until_expression_available()
	await _test_player_turn_and_defeat()
	await _test_battle_victory()
	if failure_count == 0:
		print("Battle turn flow tests passed.")
	get_tree().quit(failure_count)


func _test_unplayable_hand_draws_until_expression_available() -> void:
	var game_state := get_node("/root/GameState")
	game_state.start_new_run(STARTING_CHARACTER)
	var battle := BattleScene.instantiate() as Control
	get_tree().root.add_child(battle)
	await get_tree().process_frame

	var turn_manager := battle.get("turn_manager") as TurnManagerScript
	turn_manager.hand.clear()
	for _index in range(5):
		turn_manager.hand.append(NUMBER_CARD)
	turn_manager.draw_pile.clear()
	turn_manager.draw_pile.append(OPERATOR_CARD)

	var has_playable_expression := bool(battle.call("_draw_until_playable_expression"))
	battle.call("_rebuild_hand_display")
	var hand := battle.get("hand") as CardHand
	_assert(has_playable_expression, "The battle should draw until the hand can form an expression.")
	_assert(hand.get_child_count() == 6, "An operator should be drawn when the initial hand has only numbers.")
	_assert(
		ExpressionEvaluatorScript.can_form_expression(turn_manager.hand),
		"The refilled hand should contain a valid expression."
	)
	battle.queue_free()
	await get_tree().process_frame


func _test_player_turn_and_defeat() -> void:
	var character := STARTING_CHARACTER as CharacterDataScript
	var game_state := get_node("/root/GameState")
	game_state.start_new_run(character)
	var battle := BattleScene.instantiate() as Control
	get_tree().root.add_child(battle)
	await get_tree().process_frame

	var hand := battle.get("hand") as CardHand
	_assert(
		hand.get_child_count() >= 5 and hand.get_child_count() <= 10,
		"Combat should draw at least five cards without exceeding the hand limit."
	)
	var turn_manager := battle.get("turn_manager") as TurnManagerScript
	_assert(
		ExpressionEvaluatorScript.can_form_expression(turn_manager.hand),
		"The initial hand should contain a valid expression."
	)
	_assert(
		int(battle.get("enemy_intent_damage")) >= 5
		and int(battle.get("enemy_intent_damage")) <= 8,
		"Enemy intent should be within the configured attack range."
	)

	battle.call("_on_end_turn_pressed")
	_assert(bool(battle.get("is_retention_phase")), "Ending a turn should enter card retention selection.")
	var cards: Array = hand.get_children()
	for index in range(3):
		var card := cards[index] as GameCard
		card.is_selected = true
		battle.call("_on_card_clicked", card)
	var retained_cards: Array = battle.get("retained_cards")
	_assert(retained_cards.size() == 2, "Players should not retain more than two cards.")
	_assert(not (cards[2] as GameCard).is_selected, "A third retained card should be rejected.")

	game_state.set("energy", 0)
	game_state.set("player_shield", 4)
	battle.call("_on_end_turn_pressed")
	_assert(not bool(battle.get("is_retention_phase")), "Confirming retention should finish the turn.")
	_assert(int(battle.get("turn_number")) == 2, "A surviving enemy turn should start the next player turn.")
	_assert(
		hand.get_child_count() >= 5 and hand.get_child_count() <= 10,
		"The next player turn should draw to five cards and ensure an expression is available."
	)
	_assert(int(game_state.get("energy")) == int(game_state.get("max_energy")), "Energy should recover.")
	_assert(int(game_state.get("player_shield")) == 0, "Remaining Shield should clear at the next turn.")
	_assert(int(game_state.get("player_hp")) >= 76, "Shield should absorb the enemy attack.")
	var combat_resolver := battle.get("combat_resolver") as CombatResolver
	_assert(not combat_resolver.has_previous_result, "Combo history should reset each turn.")

	game_state.set("player_hp", 5)
	battle.call("_on_end_turn_pressed")
	battle.call("_on_end_turn_pressed")
	_assert(bool(battle.get("battle_finished")), "Lethal enemy damage should end the battle.")
	_assert(not bool(game_state.get("is_in_combat")), "A finished battle should clear combat state.")
	var end_turn_button := battle.get("end_turn_button") as Button
	_assert(end_turn_button.text == "RETURN TO MENU", "Defeat should offer a return to menu.")
	battle.queue_free()
	await get_tree().process_frame


func _test_battle_victory() -> void:
	var game_state := get_node("/root/GameState")
	game_state.start_new_run(STARTING_CHARACTER)
	var battle := BattleScene.instantiate() as Control
	get_tree().root.add_child(battle)
	await get_tree().process_frame

	var hand := battle.get("hand") as CardHand
	var expression_cards: Array = hand.get_children()
	(expression_cards[0] as GameCard).set_card_data(NUMBER_CARD)
	(expression_cards[1] as GameCard).set_card_data(OPERATOR_CARD)
	(expression_cards[2] as GameCard).set_card_data(NUMBER_CARD)
	(expression_cards[3] as GameCard).set_card_data(DOUBLE_RESULT_CARD)
	battle.set("enemy_hp", 3)
	game_state.set("energy", 3)
	for index in range(4):
		var card := expression_cards[index] as GameCard
		card.is_selected = true
		battle.call("_on_card_clicked", card)
	battle.call("_on_play_expression_pressed")

	_assert(bool(battle.get("battle_finished")), "Defeating the enemy should end the battle.")
	_assert(
		int(battle.get("enemy_hp")) == 0,
		"The double-result card should make the expression lethal."
	)
	_assert(
		(battle.get("expression_label") as Label).text.ends_with("= 4"),
		"The battle UI should show the doubled expression result."
	)
	_assert(not bool(game_state.get("is_in_combat")), "Victory should clear combat state.")
	var message_label := battle.get("message_label") as Label
	_assert(message_label.text.contains("VICTORY"), "Victory should be clearly shown in the battle UI.")
	var end_turn_button := battle.get("end_turn_button") as Button
	_assert(end_turn_button.text == "CLAIM REWARDS", "Victory should offer the reward screen.")
	_assert(bool(game_state.get("has_pending_card_reward")), "Victory should create pending card choices.")
	var reward_cards: Array = game_state.get("pending_reward_cards")
	_assert(reward_cards.size() == 3, "Victory should offer three distinct card choices.")
	_assert(int(game_state.get("gold")) >= 8 and int(game_state.get("gold")) <= 12, "Victory should grant normal Gold.")
	battle.queue_free()
	await get_tree().process_frame


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
