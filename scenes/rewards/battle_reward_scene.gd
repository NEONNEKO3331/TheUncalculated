extends Control

const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const MAP_SCENE: String = "res://scenes/map/map_scene.tscn"
const PROTOTYPE_ROOM_SCENE: String = "res://scenes/prototype_room/prototype_room.tscn"

var reward_cards: Array[GameCard] = []
var selected_card_index: int = -1
var claim_card_button: Button


func _ready() -> void:
	if not GameState.has_pending_card_reward:
		push_error("Battle Reward Scene requires pending card rewards.")
		SceneManager.change_scene_to(PROTOTYPE_ROOM_SCENE)
		return
	_build_interface()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#21183A")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var container := VBoxContainer.new()
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", 22)
	container.set_anchors_preset(Control.PRESET_CENTER)
	container.position = Vector2(-570, -310)
	container.size = Vector2(1140, 620)
	add_child(container)

	var title := Label.new()
	title.text = "BATTLE REWARDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#F3D77B"))
	container.add_child(title)

	var gold_label := Label.new()
	gold_label.text = "Gold received: +%d    Total Gold: %d" % [
		GameState.pending_reward_gold,
		GameState.gold
	]
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_label.add_theme_font_size_override("font_size", 20)
	gold_label.add_theme_color_override("font_color", Color("#80E6C0"))
	container.add_child(gold_label)

	var instruction := Label.new()
	instruction.text = "Choose one card to add to your deck, or skip the card reward."
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 17)
	instruction.add_theme_color_override("font_color", Color("#D0C5E8"))
	container.add_child(instruction)

	var card_row := HBoxContainer.new()
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_row.add_theme_constant_override("separation", 24)
	container.add_child(card_row)

	for index in range(GameState.pending_reward_cards.size()):
		var card := CARD_SCENE.instantiate() as GameCard
		card.set_card_data(GameState.pending_reward_cards[index])
		card.card_clicked.connect(_on_reward_card_clicked)
		card_row.add_child(card)
		reward_cards.append(card)

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 18)
	container.add_child(button_row)

	claim_card_button = Button.new()
	claim_card_button.text = "ADD SELECTED CARD"
	claim_card_button.custom_minimum_size = Vector2(250, 48)
	claim_card_button.disabled = true
	claim_card_button.pressed.connect(_on_claim_card_pressed)
	button_row.add_child(claim_card_button)

	var skip_button := Button.new()
	skip_button.text = "SKIP CARD REWARD"
	skip_button.custom_minimum_size = Vector2(230, 48)
	skip_button.pressed.connect(_on_skip_card_pressed)
	button_row.add_child(skip_button)


func _on_reward_card_clicked(clicked_card: GameCard) -> void:
	selected_card_index = reward_cards.find(clicked_card)
	if selected_card_index < 0:
		return
	for index in range(reward_cards.size()):
		reward_cards[index].set_selected(index == selected_card_index)
	claim_card_button.disabled = false


func _on_claim_card_pressed() -> void:
	if selected_card_index < 0:
		return
	if not GameState.claim_battle_reward_card(selected_card_index):
		push_error("Could not add the selected reward card to the run deck.")
		return
	_return_to_run()


func _on_skip_card_pressed() -> void:
	if not GameState.skip_battle_card_reward():
		push_error("Could not skip the pending battle card reward.")
		return
	_return_to_run()


func _return_to_run() -> void:
	var return_scene := MAP_SCENE if GameState.map_run != null else PROTOTYPE_ROOM_SCENE
	SceneManager.change_scene_to(return_scene)
