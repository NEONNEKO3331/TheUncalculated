extends Node

const BattleScene = preload("res://scenes/battle/battle_scene.tscn")
const StatusEffectManagerScript = preload("res://scripts/combat/status_effect_manager.gd")
const STARTING_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")
const NUMBER_FIVE_CARD = preload("res://resources/cards/number_5.tres")
const OPERATOR_CARD = preload("res://resources/cards/operator_add.tres")

var failure_count: int = 0


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_status_turns_and_enemy_weak()
	if failure_count == 0:
		print("Status effect battle flow tests passed.")
	else:
		push_error("Status effect battle flow tests failed with %d assertion(s)." % failure_count)
	get_tree().quit(failure_count)


func _test_status_turns_and_enemy_weak() -> void:
	var game_state := get_node("/root/GameState")
	game_state.start_new_run(STARTING_CHARACTER)
	var battle := BattleScene.instantiate() as Control
	get_tree().root.add_child(battle)

	var player_status := battle.get("player_status_manager") as StatusEffectManagerScript
	var enemy_status := battle.get("enemy_status_manager") as StatusEffectManagerScript
	player_status.apply_effect(StatusEffectManagerScript.Effect.BURN, 2)
	player_status.apply_effect(StatusEffectManagerScript.Effect.POISON, 2)
	enemy_status.apply_effect(StatusEffectManagerScript.Effect.FREEZE)
	battle.call("_update_player_status")

	var initial_hp := int(game_state.get("player_hp"))
	_end_player_turn(battle)
	_assert(
		int(game_state.get("player_hp")) == initial_hp - 4,
		"Burn and Poison should each deal their two-stack tick at their configured turn timing."
	)
	_assert(player_status.get_stacks(StatusEffectManagerScript.Effect.BURN) == 1, "Burn should decay after its tick.")
	_assert(player_status.get_stacks(StatusEffectManagerScript.Effect.POISON) == 1, "Poison should decay after its tick.")
	_assert(not enemy_status.has_effect(StatusEffectManagerScript.Effect.FREEZE), "Freeze should be consumed by the skipped action.")
	_assert(int(battle.get("turn_number")) == 2, "The player should resume after the enemy skips its action.")

	_end_player_turn(battle)
	_assert(player_status.get_stacks(StatusEffectManagerScript.Effect.BURN) == 0, "Burn should expire after its final tick.")
	_assert(player_status.get_stacks(StatusEffectManagerScript.Effect.POISON) == 0, "Poison should expire after its final tick.")
	_assert(int(battle.get("turn_number")) == 3, "The third player turn should follow two enemy actions.")
	var intent_label := battle.get("enemy_intent_label") as Label
	_assert(intent_label.text.contains("APPLY WEAK"), "The third enemy intent should apply Weak.")

	var hp_before_weak := int(game_state.get("player_hp"))
	_end_player_turn(battle)
	_assert(player_status.get_duration(StatusEffectManagerScript.Effect.WEAK) == 2, "The enemy should apply two-turn Weak.")
	_assert(int(game_state.get("player_hp")) == hp_before_weak, "The Weak intent should replace the enemy attack.")
	var player_status_label := battle.get("player_status_label") as Label
	_assert(player_status_label.text.contains("WEAK 2T"), "The player status UI should display Weak duration.")

	var hand := battle.get("hand") as CardHand
	var expression_cards: Array = hand.get_children()
	(expression_cards[0] as GameCard).set_card_data(NUMBER_FIVE_CARD)
	(expression_cards[1] as GameCard).set_card_data(OPERATOR_CARD)
	(expression_cards[2] as GameCard).set_card_data(NUMBER_FIVE_CARD)
	for index in range(3):
		var card := expression_cards[index] as GameCard
		card.is_selected = true
		battle.call("_on_card_clicked", card)
	battle.call("_on_play_expression_pressed")
	_assert(int(battle.get("enemy_hp")) == 43, "Weak should reduce a ten-damage expression to seven.")
	var message_label := battle.get("message_label") as Label
	_assert(message_label.text.contains("Weak reduced your damage"), "Combat feedback should explain Weak.")

	_end_player_turn(battle)
	_assert(player_status.get_duration(StatusEffectManagerScript.Effect.WEAK) == 1, "Weak should persist for one remaining player turn.")
	_end_player_turn(battle)
	_assert(not player_status.has_effect(StatusEffectManagerScript.Effect.WEAK), "Weak should expire after two player turns.")

	enemy_status.apply_effect(StatusEffectManagerScript.Effect.VULNERABLE, 1, 2)
	battle.call("_update_player_status")
	var enemy_status_label := battle.get("enemy_status_label") as Label
	_assert(enemy_status_label.text.contains("VULNERABLE 2T"), "The enemy status UI should display Vulnerable duration.")
	hand = battle.get("hand") as CardHand
	expression_cards = hand.get_children()
	(expression_cards[0] as GameCard).set_card_data(NUMBER_FIVE_CARD)
	(expression_cards[1] as GameCard).set_card_data(OPERATOR_CARD)
	(expression_cards[2] as GameCard).set_card_data(NUMBER_FIVE_CARD)
	for index in range(3):
		var card := expression_cards[index] as GameCard
		card.is_selected = true
		battle.call("_on_card_clicked", card)
	battle.call("_on_play_expression_pressed")
	_assert(int(battle.get("enemy_hp")) == 28, "Vulnerable should increase a ten-damage expression to fifteen.")
	_assert(
		(battle.get("message_label") as Label).text.contains("Vulnerable increased enemy damage taken"),
		"Combat feedback should explain Vulnerable."
	)
	battle.queue_free()


func _end_player_turn(battle: Control) -> void:
	battle.call("_on_end_turn_pressed")
	battle.call("_on_end_turn_pressed")


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
