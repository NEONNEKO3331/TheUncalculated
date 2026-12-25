extends Control

const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const MAP_SCENE: String = "res://scenes/map/map_scene.tscn"
const PROTOTYPE_ROOM_SCENE: String = "res://scenes/prototype_room/prototype_room.tscn"

var deck_cards: HBoxContainer
var deck_summary_label: Label
var message_label: Label
var upgrade_button: Button
var remove_button: Button
var selected_card: GameCard
var selected_index: int = -1


func _ready() -> void:
	_build_interface()
	_rebuild_cards()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#17112D")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "MANAGE YOUR DECK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#F3D77B"))
	layout.add_child(title)

	var instructions := Label.new()
	instructions.text = "Upgrade costs: Common 20 · Rare 25 · Epic 40 · Special 60 Gold. Remove a card for 20 Gold; keep the deck playable."
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions.add_theme_font_size_override("font_size", 15)
	instructions.add_theme_color_override("font_color", Color("#C8BDE2"))
	layout.add_child(instructions)

	deck_summary_label = Label.new()
	deck_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_summary_label.add_theme_color_override("font_color", Color("#80E6C0"))
	layout.add_child(deck_summary_label)

	var card_panel := PanelContainer.new()
	card_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(card_panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_panel.add_child(scroll)

	deck_cards = HBoxContainer.new()
	deck_cards.add_theme_constant_override("separation", 12)
	deck_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(deck_cards)

	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_color_override("font_color", Color("#D0C5E8"))
	layout.add_child(message_label)

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 16)
	layout.add_child(button_row)

	upgrade_button = Button.new()
	upgrade_button.text = "UPGRADE SELECTED CARD"
	upgrade_button.custom_minimum_size = Vector2(260, 48)
	upgrade_button.disabled = true
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	button_row.add_child(upgrade_button)

	remove_button = Button.new()
	remove_button.text = "REMOVE SELECTED CARD"
	remove_button.custom_minimum_size = Vector2(240, 48)
	remove_button.disabled = true
	remove_button.pressed.connect(_on_remove_pressed)
	button_row.add_child(remove_button)

	var done_button := Button.new()
	done_button.text = "BACK TO RUN"
	done_button.custom_minimum_size = Vector2(200, 48)
	done_button.pressed.connect(_on_done_pressed)
	button_row.add_child(done_button)


func _rebuild_cards() -> void:
	selected_card = null
	selected_index = -1
	for child in deck_cards.get_children():
		deck_cards.remove_child(child)
		child.queue_free()

	var upgradeable_count := 0
	var removable_count := 0
	for index in range(GameState.run_deck.size()):
		var card_data: CardData = GameState.run_deck[index]
		var card := CARD_SCENE.instantiate() as GameCard
		card.set_card_data(card_data)
		card.card_clicked.connect(_on_card_clicked.bind(index))
		if GameState.can_remove_run_deck_card(index):
			removable_count += 1
		if GameState.can_upgrade_run_deck_card(index):
			upgradeable_count += 1
		else:
			card.tooltip_text = "Not upgradeable. Removal is available only if the deck stays playable."
		deck_cards.add_child(card)

	deck_summary_label.text = "%d cards · %d upgradeable · %d safely removable" % [
		GameState.run_deck.size(),
		upgradeable_count,
		removable_count
	]
	_update_selection_state()


func _on_card_clicked(card: GameCard, index: int) -> void:
	if card.is_selected:
		if selected_card != null and selected_card != card:
			selected_card.is_selected = false
			selected_card.call("_update_card_style")
		selected_card = card
		selected_index = index
	elif selected_card == card:
		selected_card = null
		selected_index = -1
	_update_selection_state()


func _update_selection_state() -> void:
	var upgrade_cost: int = GameState.get_run_deck_card_upgrade_cost(selected_index)
	var can_upgrade := upgrade_cost >= 0 and GameState.gold >= upgrade_cost
	upgrade_button.disabled = not can_upgrade
	upgrade_button.text = (
		"UPGRADE · %d GOLD" % upgrade_cost
		if upgrade_cost >= 0
		else "UPGRADE SELECTED CARD"
	)
	var can_remove := (
		selected_index >= 0
		and GameState.gold >= GameState.DECK_CARD_REMOVAL_COST
		and GameState.can_remove_run_deck_card(selected_index)
	)
	remove_button.disabled = not can_remove
	if selected_card == null:
		message_label.text = "Select a card to view its available actions."
	elif upgrade_cost >= 0 and can_remove:
		message_label.text = "%s can be upgraded for %d or removed for %d Gold." % [
			selected_card.card_data.card_name,
			upgrade_cost,
			GameState.DECK_CARD_REMOVAL_COST
		]
	elif upgrade_cost >= 0:
		message_label.text = "%s upgrade costs %d Gold; removal needs %d Gold and a playable deck." % [
			selected_card.card_data.card_name,
			upgrade_cost,
			GameState.DECK_CARD_REMOVAL_COST
		]
	elif can_remove:
		message_label.text = "%s can be removed for %d Gold." % [
			selected_card.card_data.card_name,
			GameState.DECK_CARD_REMOVAL_COST
		]
	else:
		message_label.text = "Keep at least five cards and one valid expression."


func _on_upgrade_pressed() -> void:
	if selected_index < 0:
		return
	var upgrade_cost: int = GameState.get_run_deck_card_upgrade_cost(selected_index)
	if upgrade_cost >= 0 and GameState.gold < upgrade_cost:
		message_label.text = "Upgrade needs %d Gold." % upgrade_cost
		return
	if not GameState.upgrade_run_deck_card(selected_index):
		_rebuild_cards()
		message_label.text = "The selected card could not be upgraded."
		return

	var upgraded_card: CardData = GameState.run_deck[selected_index]
	_rebuild_cards()
	message_label.text = "%s upgraded for %d Gold." % [upgraded_card.card_name, upgrade_cost]


func _on_remove_pressed() -> void:
	if selected_index < 0:
		return
	var removed_card_name := selected_card.card_data.card_name
	if not GameState.remove_run_deck_card_for_gold(selected_index):
		_rebuild_cards()
		message_label.text = "Removal needs %d Gold and must leave at least five playable cards." % GameState.DECK_CARD_REMOVAL_COST
		return

	_rebuild_cards()
	message_label.text = "%s removed for %d Gold." % [removed_card_name, GameState.DECK_CARD_REMOVAL_COST]


func _on_done_pressed() -> void:
	if GameState.map_run != null:
		if not GameState.complete_active_map_node():
			push_error("The deck management map node could not be completed.")
			return
		SceneManager.change_scene_to(MAP_SCENE)
		return
	SceneManager.change_scene_to(PROTOTYPE_ROOM_SCENE)
