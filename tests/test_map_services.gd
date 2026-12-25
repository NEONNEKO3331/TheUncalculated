extends Node

const MapScene = preload("res://scenes/map/map_scene.tscn")
const MapServiceScene = preload("res://scenes/map/map_service_scene.tscn")
const DeckManagementScene = preload("res://scenes/deck_upgrade/deck_upgrade.tscn")
const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")
const CARD_DATABASE = preload("res://resources/cards/card_database.tres")
const CTHUGHA_CHARACTER = preload("res://resources/characters/cthugha_girl.tres")
const EPIC_RARITY_ID: int = 3

var failure_count: int = 0


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_map_progression_ui()
	await _test_shop_and_paid_healing()
	await _test_rest_healing()
	await _test_paid_deck_removal()
	if failure_count == 0:
		print("Map service tests passed.")
	get_tree().quit(failure_count)


func _test_map_progression_ui() -> void:
	GameState.start_new_run(CTHUGHA_CHARACTER)
	_assert(GameState.begin_map_run(1001), "A new character run should generate a map.")
	var map_screen := MapScene.instantiate() as Control
	get_tree().root.add_child(map_screen)
	var map_graph = map_screen.get("map_graph")
	_assert(
		map_graph.get("map_run") == GameState.map_run,
		"The map UI should render the run's generated map."
	)
	var starting_nodes = GameState.map_run.get_available_nodes()
	_assert(not starting_nodes.is_empty(), "The first floor should be selectable.")
	var second_floor_nodes = GameState.map_run.get_nodes_on_floor(1)
	_assert(
		not GameState.map_run.can_select_node(second_floor_nodes[0].node_id),
		"Path restrictions should prevent skipping the first floor."
	)
	map_screen.queue_free()
	await get_tree().process_frame


func _test_shop_and_paid_healing() -> void:
	GameState.start_new_run(CTHUGHA_CHARACTER)
	GameState.begin_map_run(2002)
	var shop_node := _find_node(MapNodeDataScript.NodeType.SHOP)
	_activate_node(shop_node)
	GameState.gold = 500
	var initial_deck_size: int = GameState.run_deck.size()
	var shop := MapServiceScene.instantiate() as Control
	get_tree().root.add_child(shop)
	await get_tree().process_frame

	_assert(shop_node.shop_offer_card_ids.size() == 7, "Each shop should display seven offers.")
	_assert(_are_distinct(shop_node.shop_offer_card_ids), "Shop offers should be distinct.")
	var database := CARD_DATABASE
	for card_id in shop_node.shop_offer_card_ids:
		var card = database.get_card_by_id(card_id)
		_assert(
			card.character_id.is_empty() or card.character_id == CTHUGHA_CHARACTER.character_id,
			"Shop cards should be available to the selected character."
		)
	_assert(
		int(shop.call("_get_card_price", CardDataScript.Rarity.COMMON)) == 20
		and int(shop.call("_get_card_price", CardDataScript.Rarity.RARE)) == 40
		and int(shop.call("_get_card_price", EPIC_RARITY_ID)) == 60
		and int(shop.call("_get_card_price", CardDataScript.Rarity.SPECIAL)) == 60,
		"Shop prices should follow card rarity."
	)

	var expected_cost := 0
	for index in range(3):
		var card_id: String = shop_node.shop_offer_card_ids[index]
		var card_data = database.get_card_by_id(card_id)
		var price := int(shop.call("_get_card_price", card_data.rarity))
		expected_cost += price
		shop.call("_on_buy_card_pressed", card_id, price)
	_assert(shop_node.shop_purchase_count == 3, "A shop should allow up to three purchases.")
	shop.call(
		"_on_buy_card_pressed",
		shop_node.shop_offer_card_ids[3],
		int(shop.call("_get_card_price", database.get_card_by_id(shop_node.shop_offer_card_ids[3]).rarity))
	)
	_assert(shop_node.shop_purchase_count == 3, "A fourth shop purchase should be rejected.")
	_assert(GameState.run_deck.size() == initial_deck_size + 3, "Purchased cards should join the run deck.")
	_assert(GameState.gold == 500 - expected_cost, "Each purchase should charge the listed rarity price.")

	GameState.gold = 60
	GameState.player_hp = 20
	shop.call("_on_heal_pressed")
	shop.call("_on_heal_pressed")
	shop.call("_on_heal_pressed")
	_assert(GameState.player_hp == 68, "Each paid heal should restore 30% of maximum HP.")
	_assert(GameState.gold == 0, "Paid heals should each cost 30 Gold.")
	_assert(shop_node.healing_purchase_count == 2, "Healing should be limited to twice per node.")
	shop.queue_free()
	await get_tree().process_frame


func _test_rest_healing() -> void:
	GameState.start_new_run(CTHUGHA_CHARACTER)
	GameState.begin_map_run(3003)
	var rest_node := _find_node(MapNodeDataScript.NodeType.REST)
	_activate_node(rest_node)
	GameState.gold = 60
	GameState.player_hp = 20
	var rest := MapServiceScene.instantiate() as Control
	get_tree().root.add_child(rest)
	await get_tree().process_frame
	rest.call("_on_heal_pressed")
	rest.call("_on_heal_pressed")
	rest.call("_on_heal_pressed")
	_assert(GameState.player_hp == 68, "Rest nodes should use the same paid healing rules.")
	_assert(rest_node.healing_purchase_count == 2, "Rest healing should stop after two purchases.")
	rest.queue_free()
	await get_tree().process_frame


func _test_paid_deck_removal() -> void:
	GameState.start_new_run(CTHUGHA_CHARACTER)
	GameState.begin_map_run(4004)
	var deck_node := _find_node(MapNodeDataScript.NodeType.DECK_MANAGEMENT)
	_activate_node(deck_node)
	GameState.gold = 50
	var removable_index := -1
	for index in range(GameState.run_deck.size()):
		if GameState.can_remove_run_deck_card(index):
			removable_index = index
			break
	_assert(removable_index >= 0, "The starting deck should contain at least one safely removable card.")
	if removable_index < 0:
		return
	var deck_size := GameState.run_deck.size()
	var manager := DeckManagementScene.instantiate() as Control
	get_tree().root.add_child(manager)
	await get_tree().process_frame
	var card := (manager.get("deck_cards") as HBoxContainer).get_child(removable_index) as GameCard
	card.is_selected = true
	manager.call("_on_card_clicked", card, removable_index)
	manager.call("_on_remove_pressed")
	_assert(GameState.run_deck.size() == deck_size - 1, "The deck service should remove a card.")
	_assert(GameState.gold == 0, "Removing a card should cost 50 Gold.")
	manager.queue_free()
	await get_tree().process_frame


func _find_node(node_type: int) -> MapNodeDataScript:
	for map_node in GameState.map_run.nodes:
		if map_node.node_type == node_type:
			return map_node
	return null


func _activate_node(map_node: MapNodeDataScript) -> void:
	_assert(map_node != null, "The generated map should contain the requested service node.")
	if map_node == null:
		return
	map_node.is_visited = true
	GameState.map_run.active_node_id = map_node.node_id


func _are_distinct(card_ids: Array[String]) -> bool:
	var seen_ids: Dictionary = {}
	for card_id in card_ids:
		if seen_ids.has(card_id):
			return false
		seen_ids[card_id] = true
	return true


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
