extends Control

const MAP_SCENE: String = "res://scenes/map/map_scene.tscn"
const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const CARD_DATABASE = preload("res://resources/cards/card_database.tres")
const CardDatabaseScript = preload("res://scripts/cards/card_database.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")
const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")

const HEAL_COST: int = 30
const SHOP_CARD_COUNT: int = 7
const MAX_SHOP_PURCHASES: int = 3
const MAX_HEALS_PER_NODE: int = 2
const EPIC_RARITY_ID: int = 3

var service_node: MapNodeDataScript
var content: VBoxContainer
var stats_label: Label
var message_label: Label
var heal_button: Button
var card_database: CardDatabaseScript


func _ready() -> void:
	card_database = CARD_DATABASE as CardDatabaseScript
	if GameState.map_run == null:
		push_error("A map service requires an active run map.")
		SceneManager.change_scene_to(MAP_SCENE)
		return
	service_node = GameState.map_run.get_node_by_id(GameState.map_run.active_node_id)
	if service_node == null or not _is_service_node(service_node.node_type):
		push_error("The active map node is not a service node.")
		SceneManager.change_scene_to(MAP_SCENE)
		return
	if service_node.node_type == MapNodeDataScript.NodeType.SHOP and not _ensure_shop_offers():
		push_error("The shop could not generate seven distinct character-eligible cards.")
		SceneManager.change_scene_to(MAP_SCENE)
		return
	_build_interface()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#21183A")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var title := Label.new()
	title.text = _get_service_title()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 29)
	title.add_theme_color_override("font_color", Color("#F3D77B"))
	layout.add_child(title)

	stats_label = Label.new()
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.add_theme_color_override("font_color", Color("#80E6C0"))
	layout.add_child(stats_label)
	_update_stats()

	var instruction := Label.new()
	instruction.text = _get_service_description()
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_color_override("font_color", Color("#D0C5E8"))
	layout.add_child(instruction)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	_build_service_content()

	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_color_override("font_color", Color("#D0C5E8"))
	layout.add_child(message_label)

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 16)
	layout.add_child(button_row)

	if (
		service_node.node_type == MapNodeDataScript.NodeType.SHOP
		or service_node.node_type == MapNodeDataScript.NodeType.REST
	):
		heal_button = Button.new()
		heal_button.custom_minimum_size = Vector2(260, 46)
		heal_button.pressed.connect(_on_heal_pressed)
		button_row.add_child(heal_button)
		_update_heal_button()

	var leave_button := Button.new()
	leave_button.text = "LEAVE NODE"
	leave_button.custom_minimum_size = Vector2(220, 46)
	leave_button.pressed.connect(_on_leave_node_pressed)
	button_row.add_child(leave_button)


func _build_service_content() -> void:
	match service_node.node_type:
		MapNodeDataScript.NodeType.SHOP:
			_build_shop_offers()
		MapNodeDataScript.NodeType.REST:
			var rest_label := Label.new()
			rest_label.text = "Spend Gold to recover health. You may heal twice at this node."
			rest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			content.add_child(rest_label)


func _build_shop_offers() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(grid)

	for index in range(service_node.shop_offer_card_ids.size()):
		var card_id := service_node.shop_offer_card_ids[index]
		var card_data := card_database.get_card_by_id(card_id)
		if card_data == null:
			push_error("Shop offer is missing from the card database: %s." % card_id)
			continue
		var offer := VBoxContainer.new()
		offer.add_theme_constant_override("separation", 4)
		var card := CARD_SCENE.instantiate() as GameCard
		card.set_card_data(card_data)
		offer.add_child(card)

		var price := _get_card_price(card_data.rarity)
		var rarity_label := Label.new()
		rarity_label.text = "%s · %d GOLD" % [_get_rarity_name(card_data.rarity), price]
		rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		offer.add_child(rarity_label)
		var buy_button := Button.new()
		buy_button.custom_minimum_size.y = 38
		if service_node.purchased_card_ids.has(card_id):
			buy_button.text = "PURCHASED"
			buy_button.disabled = true
		else:
			buy_button.text = "BUY · %d GOLD" % price
			buy_button.disabled = (
				GameState.gold < price
				or service_node.shop_purchase_count >= MAX_SHOP_PURCHASES
			)
			buy_button.pressed.connect(_on_buy_card_pressed.bind(card_id, price))
		offer.add_child(buy_button)
		grid.add_child(offer)


func _ensure_shop_offers() -> bool:
	if service_node.shop_offer_card_ids.size() == SHOP_CARD_COUNT:
		return true
	if not service_node.shop_offer_card_ids.is_empty():
		return false
	var available_cards: Array[CardData] = card_database.get_cards_for_character(
		GameState.selected_character.character_id
	)
	if available_cards.size() < SHOP_CARD_COUNT:
		return false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _index in range(SHOP_CARD_COUNT):
		var card_index := rng.randi_range(0, available_cards.size() - 1)
		service_node.shop_offer_card_ids.append(available_cards.pop_at(card_index).card_id)
	return true


func _on_buy_card_pressed(card_id: String, price: int) -> void:
	if service_node.shop_purchase_count >= MAX_SHOP_PURCHASES:
		return
	var card_data := card_database.get_card_by_id(card_id)
	if card_data == null or service_node.purchased_card_ids.has(card_id):
		push_error("The selected shop offer is no longer available.")
		return
	if not GameState.buy_run_deck_card(card_data, price):
		message_label.text = "You do not have enough Gold for this card."
		return
	service_node.purchased_card_ids.append(card_id)
	service_node.shop_purchase_count += 1
	message_label.text = "%s added to your deck." % card_data.card_name
	_update_stats()
	_build_shop_offers()


func _on_heal_pressed() -> void:
	if service_node.healing_purchase_count >= MAX_HEALS_PER_NODE:
		message_label.text = "You have used both healing visits at this node."
		return
	if GameState.player_hp >= GameState.max_player_hp:
		message_label.text = "Your health is already full."
		return
	if not GameState.spend_gold(HEAL_COST):
		message_label.text = "You need %d Gold to heal." % HEAL_COST
		return
	var heal_amount: int = max(1, int(ceil(float(GameState.max_player_hp) * 0.3)))
	GameState.heal(heal_amount)
	service_node.healing_purchase_count += 1
	message_label.text = "Recovered %d HP for %d Gold." % [heal_amount, HEAL_COST]
	_update_stats()
	_update_heal_button()


func _update_heal_button() -> void:
	if heal_button == null:
		return
	var heals_left := MAX_HEALS_PER_NODE - service_node.healing_purchase_count
	heal_button.text = "HEAL 30%% · %d GOLD (%d LEFT)" % [HEAL_COST, heals_left]
	heal_button.disabled = (
		heals_left <= 0
		or GameState.player_hp >= GameState.max_player_hp
		or GameState.gold < HEAL_COST
	)


func _on_leave_node_pressed() -> void:
	if not GameState.complete_active_map_node():
		push_error("The current service node could not be completed.")
		return
	SceneManager.change_scene_to(MAP_SCENE)


func _update_stats() -> void:
	if stats_label == null:
		return
	stats_label.text = "HP %d/%d    GOLD %d" % [
		GameState.player_hp,
		GameState.max_player_hp,
		GameState.gold
	]


func _get_card_price(rarity: int) -> int:
	if rarity == EPIC_RARITY_ID:
		return 60
	match rarity:
		CardDataScript.Rarity.COMMON:
			return 20
		CardDataScript.Rarity.RARE:
			return 40
		CardDataScript.Rarity.SPECIAL:
			return 60
	return -1


func _get_rarity_name(rarity: int) -> String:
	if rarity == EPIC_RARITY_ID:
		return "EPIC"
	match rarity:
		CardDataScript.Rarity.COMMON:
			return "COMMON"
		CardDataScript.Rarity.RARE:
			return "RARE"
		CardDataScript.Rarity.SPECIAL:
			return "SPECIAL"
	return "UNKNOWN"


func _get_service_title() -> String:
	match service_node.node_type:
		MapNodeDataScript.NodeType.SHOP:
			return "COSMIC MARKET"
		MapNodeDataScript.NodeType.REST:
			return "QUIET REST"
	return "UNKNOWN SERVICE"


func _get_service_description() -> String:
	match service_node.node_type:
		MapNodeDataScript.NodeType.SHOP:
			return "Seven cards are for sale. Prices: Common 20 · Rare 40 · Epic/Special 60. Buy up to three."
		MapNodeDataScript.NodeType.REST:
			return "Recover 30 percent of maximum HP for %d Gold, up to twice." % HEAL_COST
	return ""


func _is_service_node(node_type: int) -> bool:
	return (
		node_type == MapNodeDataScript.NodeType.SHOP
		or node_type == MapNodeDataScript.NodeType.REST
	)
