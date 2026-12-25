extends Node

const BattleRewardScene = preload("res://scenes/rewards/battle_reward_scene.tscn")
const BattleRewardDataScript = preload("res://scripts/rewards/battle_reward_data.gd")
const BattleRewardGeneratorScript = preload("res://scripts/rewards/battle_reward_generator.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")
const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")
const CARD_DATABASE = preload("res://resources/cards/card_database.tres")
const NORMAL_REWARD = preload("res://resources/rewards/normal_battle_reward.tres")
const ELITE_REWARD = preload("res://resources/rewards/elite_battle_reward.tres")
const BOSS_REWARD = preload("res://resources/rewards/boss_battle_reward.tres")
const CTHUGHA_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")
const CTHULHU_CHARACTER = preload("res://resources/characters/cthulhu_girl.tres")

var failure_count: int = 0


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_normal_and_elite_rewards()
	_test_boss_reward_composition()
	_test_reward_generation_errors()
	await _test_claim_skip_and_reward_screen()
	if failure_count == 0:
		print("Battle reward tests passed.")
	get_tree().quit(failure_count)


func _test_normal_and_elite_rewards() -> void:
	var generator := BattleRewardGeneratorScript.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var normal: Dictionary = generator.generate(NORMAL_REWARD, CARD_DATABASE, "cthugha_girl", rng)
	_assert(bool(normal["success"]), "Normal enemy rewards should generate.")
	_assert(int(normal["gold"]) >= 8 and int(normal["gold"]) <= 12, "Normal Gold should be 8-12.")
	_assert_card_pool(normal["cards"], "cthugha_girl", CardDataScript.Rarity.COMMON, CardDataScript.Rarity.RARE)

	rng.seed = 202
	var elite: Dictionary = generator.generate(ELITE_REWARD, CARD_DATABASE, "cthulhu_girl", rng)
	_assert(bool(elite["success"]), "Elite enemy rewards should generate.")
	_assert(int(elite["gold"]) >= 16 and int(elite["gold"]) <= 22, "Elite Gold should be 16-22.")
	_assert_card_pool(elite["cards"], "cthulhu_girl", CardDataScript.Rarity.RARE, CardDataScript.Rarity.SPECIAL)


func _test_boss_reward_composition() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var generated: Dictionary = BattleRewardGeneratorScript.new().generate(
		BOSS_REWARD,
		CARD_DATABASE,
		"cthulhu_girl",
		rng
	)
	_assert(bool(generated["success"]), "Boss rewards should generate.")
	_assert(int(generated["gold"]) >= 30 and int(generated["gold"]) <= 40, "Boss Gold should be 30-40.")
	var cards: Array = generated["cards"]
	_assert(cards.size() == 3, "Boss rewards should offer three cards.")
	var special_count := 0
	var rare_count := 0
	for card in cards:
		if card.rarity == CardDataScript.Rarity.SPECIAL:
			special_count += 1
		elif card.rarity == CardDataScript.Rarity.RARE:
			rare_count += 1
	_assert(special_count == 1 and rare_count == 2, "Boss choices should include one Special and two Rare cards.")
	_assert(_are_distinct(cards), "Boss card choices should be distinct.")


func _test_reward_generation_errors() -> void:
	var impossible_reward := BattleRewardDataScript.new()
	impossible_reward.minimum_card_rarity = CardDataScript.Rarity.SPECIAL
	impossible_reward.maximum_card_rarity = CardDataScript.Rarity.SPECIAL
	impossible_reward.guaranteed_special_cards = 1
	impossible_reward.card_choice_count = 3
	var failed: Dictionary = BattleRewardGeneratorScript.new().generate(
		impossible_reward,
		CARD_DATABASE,
		"cthugha_girl",
		RandomNumberGenerator.new()
	)
	_assert(not bool(failed["success"]), "Reward generation should report an insufficient distinct card pool.")
	_assert(not String(failed["error"]).is_empty(), "Reward generation errors should be explicit.")


func _test_claim_skip_and_reward_screen() -> void:
	var game_state := get_node("/root/GameState")
	game_state.start_new_run(CTHUGHA_CHARACTER)
	var generator := BattleRewardGeneratorScript.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var generated: Dictionary = generator.generate(NORMAL_REWARD, CARD_DATABASE, "cthugha_girl", rng)
	var offers: Array = generated["cards"]
	var starting_deck_size: int = game_state.run_deck.size()
	_assert(game_state.prepare_battle_reward(int(generated["gold"]), offers), "Victory should prepare rewards.")
	_assert(game_state.gold == int(generated["gold"]), "Gold should be granted as soon as rewards are prepared.")
	_assert(game_state.has_pending_card_reward, "Card choices should remain pending until claimed or skipped.")

	var reward_scene := BattleRewardScene.instantiate() as Control
	get_tree().root.add_child(reward_scene)
	await get_tree().process_frame
	var reward_card_nodes: Array = reward_scene.get("reward_cards")
	_assert(reward_card_nodes.size() == 3, "The reward screen should display all three choices.")
	_assert(
		(reward_scene.get("claim_card_button") as Button).disabled,
		"A card must be selected before it can be claimed."
	)
	reward_scene.call("_on_reward_card_clicked", reward_card_nodes[0])
	_assert(
		not (reward_scene.get("claim_card_button") as Button).disabled,
		"Selecting a reward card should enable the claim button."
	)
	reward_scene.queue_free()
	await get_tree().process_frame

	var claimed_card_id: String = offers[1].card_id
	_assert(game_state.claim_battle_reward_card(1), "A selected reward card should be claimable.")
	_assert(game_state.run_deck.size() == starting_deck_size + 1, "Claiming a card should add it to the run deck.")
	_assert(game_state.run_deck.back().card_id == claimed_card_id, "The selected card should be added.")
	_assert(game_state.run_deck.back() != offers[1], "Reward cards should be copied for the current run.")
	_assert(not game_state.has_pending_card_reward, "Claiming a card should clear the pending reward.")
	_assert(game_state.gold == int(generated["gold"]), "Claiming the card should preserve the granted Gold.")

	var deck_size_before_skip: int = game_state.run_deck.size()
	_assert(game_state.prepare_battle_reward(8, offers), "A subsequent reward should be preparable.")
	_assert(game_state.skip_battle_card_reward(), "A pending card reward should be skippable.")
	_assert(game_state.run_deck.size() == deck_size_before_skip, "Skipping should not add a card.")
	_assert(game_state.gold == int(generated["gold"]) + 8, "Skipping should keep the Gold reward.")
	_assert(not game_state.has_pending_card_reward, "Skipping should clear the pending reward.")
	_test_map_reward_completion(game_state, offers, true)
	_test_map_reward_completion(game_state, offers, false)
	game_state.start_new_run(CTHUGHA_CHARACTER)


func _test_map_reward_completion(
	game_state: Node,
	offers: Array,
	claim_card: bool
) -> void:
	game_state.start_new_run(CTHUGHA_CHARACTER)
	_assert(game_state.begin_map_run(505), "A new run should create a map before testing battle rewards.")
	var starting_nodes: Array = game_state.map_run.get_available_nodes()
	var battle_node = starting_nodes[0] as MapNodeDataScript
	_assert(
		battle_node.node_type == MapNodeDataScript.NodeType.NORMAL_BATTLE,
		"The starting map nodes should be normal battles."
	)
	_assert(game_state.select_map_node(battle_node.node_id), "A starting battle node should be selectable.")
	_assert(game_state.prepare_battle_reward(8, offers), "A map battle should prepare its reward.")

	if claim_card:
		_assert(game_state.claim_battle_reward_card(0), "Claiming a map battle reward should succeed.")
	else:
		_assert(game_state.skip_battle_card_reward(), "Skipping a map battle reward should succeed.")
	_assert(battle_node.is_completed, "Claiming or skipping should complete the active battle map node.")
	_assert(
		not game_state.map_run.get_available_nodes().is_empty(),
		"Completing a battle reward should unlock the next map choices."
	)


func _assert_card_pool(cards: Array, character_id: String, minimum_rarity: int, maximum_rarity: int) -> void:
	_assert(cards.size() == 3, "Rewards should offer exactly three cards.")
	_assert(_are_distinct(cards), "Reward choices should be distinct.")
	for card in cards:
		_assert(
			card.character_id.is_empty() or card.character_id == character_id,
			"Reward choices should be available to the selected character."
		)
		_assert(
			card.rarity >= minimum_rarity and card.rarity <= maximum_rarity,
			"Reward card rarity should match the configured pool."
		)


func _are_distinct(cards: Array) -> bool:
	var seen_ids: Dictionary = {}
	for card in cards:
		if seen_ids.has(card.card_id):
			return false
		seen_ids[card.card_id] = true
	return true


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
