extends Node

const BattleScene = preload("res://scenes/battle/battle_scene.tscn")
const CardDataScript = preload("res://scripts/cards/card_data.gd")
const TurnManagerScript = preload("res://scripts/combat/turn_manager.gd")
const StatusEffectManagerScript = preload("res://scripts/combat/status_effect_manager.gd")
const CTHUGHA_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")
const CTHUGHA_BURN_SKILL = preload("res://resources/cards/skill_cthugha_burn.tres")
const CTHUGHA_VULNERABLE_SKILL = preload("res://resources/cards/skill_cthugha_vulnerable.tres")
const CTHULHU_SHIELD_SKILL = preload("res://resources/cards/skill_cthulhu_shield.tres")
const CTHULHU_FREEZE_SKILL = preload("res://resources/cards/skill_cthulhu_freeze.tres")

var failure_count: int = 0


func _ready() -> void:
	await _run_tests()


func _run_tests() -> void:
	var game_state := get_node("/root/GameState")
	game_state.call("start_new_run", CTHUGHA_CHARACTER)
	var battle := BattleScene.instantiate() as Control
	get_tree().root.call_deferred("add_child", battle)
	await get_tree().process_frame

	var turn_manager := battle.get("turn_manager") as TurnManagerScript
	var enemy_status := battle.get("enemy_status_manager") as StatusEffectManagerScript
	if turn_manager == null or enemy_status == null:
		_assert(false, "The battle should initialize its turn and status managers.")
		get_tree().quit(failure_count)
		return

	_test_skill(
		battle,
		game_state,
		turn_manager,
		enemy_status,
		CTHUGHA_BURN_SKILL,
		2,
		2,
		0,
		0,
		false
	)
	await get_tree().process_frame
	_test_skill(
		battle,
		game_state,
		turn_manager,
		enemy_status,
		CTHUGHA_VULNERABLE_SKILL,
		2,
		0,
		2,
		0,
		false
	)
	await get_tree().process_frame
	_test_skill(
		battle,
		game_state,
		turn_manager,
		enemy_status,
		CTHULHU_SHIELD_SKILL,
		2,
		0,
		0,
		5,
		false
	)
	await get_tree().process_frame
	_test_skill(
		battle,
		game_state,
		turn_manager,
		enemy_status,
		CTHULHU_FREEZE_SKILL,
		1,
		0,
		0,
		0,
		true
	)

	if failure_count == 0:
		print("Character skill card flow tests passed.")
	battle.queue_free()
	get_tree().quit(failure_count)


func _test_skill(
	battle: Control,
	game_state: Node,
	turn_manager: TurnManagerScript,
	enemy_status: StatusEffectManagerScript,
	skill_data: CardDataScript,
	expected_energy: int,
	expected_burn: int,
	expected_vulnerable_duration: int,
	expected_shield: int,
	expected_freeze: bool
) -> void:
	enemy_status.active_effects.clear()
	game_state.set("energy", expected_energy + skill_data.energy_cost)
	game_state.set("player_shield", 0)
	turn_manager.hand.clear()
	turn_manager.hand.append(skill_data)
	battle.call("_rebuild_hand_display")
	var hand := battle.get("hand") as CardHand
	if hand == null or hand.get_child_count() != 1:
		_assert(false, "The test skill should be shown in the hand.")
		return
	var skill_card := hand.get_child(0) as GameCard
	skill_card.is_selected = true
	battle.call("_on_card_clicked", skill_card)
	battle.call("_on_play_expression_pressed")

	_assert(int(game_state.get("energy")) == expected_energy, "%s should spend the configured Energy." % skill_data.card_name)
	_assert(
		enemy_status.get_stacks(StatusEffectManagerScript.Effect.BURN) == expected_burn,
		"%s should apply the expected Burn stacks." % skill_data.card_name
	)
	_assert(
		enemy_status.get_duration(StatusEffectManagerScript.Effect.VULNERABLE)
		== expected_vulnerable_duration,
		"%s should apply the expected Vulnerable duration." % skill_data.card_name
	)
	_assert(
		int(game_state.get("player_shield")) == expected_shield,
		"%s should grant the expected Shield." % skill_data.card_name
	)
	_assert(
		enemy_status.has_effect(StatusEffectManagerScript.Effect.FREEZE) == expected_freeze,
		"%s should apply the expected Freeze state." % skill_data.card_name
	)
	_assert(turn_manager.discard_pile.has(skill_data), "%s should be discarded after use." % skill_data.card_name)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
