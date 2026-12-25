extends Control

const MAIN_MENU_SCENE: String = "res://scenes/main_menu/main_menu.tscn"
const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const BattleBackgroundScript = preload("res://scripts/ui/battle_background.gd")
const STARTING_HAND_SIZE: int = 5
const ENEMY_NAME: String = "VOID WISP"
const ENEMY_MAX_HP: int = 50

var selected_character: CharacterDataScript
var player_hp_bar: ProgressBar
var player_hp_label: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_label: Label
var energy_label: Label
var message_label: Label
var hand: CardHand


func _ready() -> void:
	selected_character = GameState.get("selected_character") as CharacterDataScript
	if selected_character == null:
		push_error("Battle Scene requires a selected character. Start a new game from the Main Menu.")
		SceneManager.change_scene_to(MAIN_MENU_SCENE)
		return

	var starting_deck: Array = GameState.get("starting_deck")
	if starting_deck.size() < STARTING_HAND_SIZE:
		push_error("Battle Scene requires at least five cards in the selected character's starting deck.")
		SceneManager.change_scene_to(MAIN_MENU_SCENE)
		return

	GameState.set("is_in_combat", true)
	_build_interface()
	_populate_hand(starting_deck)
	_update_player_status()


func _build_interface() -> void:
	var background := BattleBackgroundScript.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	layout.add_child(_build_header())
	layout.add_child(_build_battlefield())
	layout.add_child(_build_hand_panel())
	layout.add_child(_build_footer())


func _build_header() -> Control:
	var header := HBoxContainer.new()
	header.custom_minimum_size.y = 42

	var title := Label.new()
	title.text = "THE UNCALCULATED"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("#F3D77B"))
	header.add_child(title)

	var encounter := Label.new()
	encounter.text = "FLOOR %d  ·  FIRST ENCOUNTER" % int(GameState.get("current_floor"))
	encounter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	encounter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	encounter.add_theme_font_size_override("font_size", 14)
	encounter.add_theme_color_override("font_color", Color("#C8BDE2"))
	header.add_child(encounter)

	var leave_button := Button.new()
	leave_button.text = "LEAVE BATTLE"
	leave_button.pressed.connect(_on_leave_battle_pressed)
	header.add_child(leave_button)
	return header


func _build_battlefield() -> Control:
	var battlefield := HBoxContainer.new()
	battlefield.custom_minimum_size.y = 235
	battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battlefield.add_theme_constant_override("separation", 18)

	battlefield.add_child(_build_actor_panel(
		selected_character.character_name,
		selected_character.character_title,
		selected_character.portrait_symbol,
		selected_character.portrait_color,
		selected_character.accent_color,
		true
	))

	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 10)

	var versus_label := Label.new()
	versus_label.text = "VS"
	versus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	versus_label.add_theme_font_size_override("font_size", 44)
	versus_label.add_theme_color_override("font_color", Color("#F3D77B"))
	center.add_child(versus_label)

	var encounter_label := Label.new()
	encounter_label.text = "A cosmic anomaly blocks the path."
	encounter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	encounter_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	encounter_label.add_theme_font_size_override("font_size", 15)
	encounter_label.add_theme_color_override("font_color", Color("#C8BDE2"))
	center.add_child(encounter_label)
	battlefield.add_child(center)

	battlefield.add_child(_build_actor_panel(
		ENEMY_NAME,
		"Unstable cosmic anomaly",
		"?",
		Color("#24193D"),
		Color("#C29AFF"),
		false
	))
	return battlefield


func _build_actor_panel(
	actor_name: String,
	actor_title: String,
	portrait_symbol: String,
	portrait_color: Color,
	accent_color: Color,
	is_player: bool
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(280, 0)
	panel.size_flags_horizontal = Control.SIZE_FILL
	panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color("#1B1932"), Color("#534A70"), 2)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 8)
	margin.add_child(content)

	var portrait := PanelContainer.new()
	portrait.custom_minimum_size.y = 90
	portrait.add_theme_stylebox_override(
		"panel",
		_make_panel_style(portrait_color, accent_color, 2)
	)
	var symbol_label := Label.new()
	symbol_label.text = portrait_symbol
	symbol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	symbol_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	symbol_label.add_theme_font_size_override("font_size", 48)
	symbol_label.add_theme_color_override("font_color", accent_color)
	portrait.add_child(symbol_label)
	content.add_child(portrait)

	var name_label := Label.new()
	name_label.text = actor_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", accent_color)
	content.add_child(name_label)

	var title_label := Label.new()
	title_label.text = actor_title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 13)
	title_label.add_theme_color_override("font_color", Color("#A99ACD"))
	content.add_child(title_label)

	var hp_bar := ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size.y = 18
	_style_progress_bar(hp_bar, Color("#E87978"))
	content.add_child(hp_bar)

	var hp_label := Label.new()
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 14)
	hp_label.add_theme_color_override("font_color", Color("#E7E0F4"))
	content.add_child(hp_label)

	if is_player:
		player_hp_bar = hp_bar
		player_hp_label = hp_label
	else:
		enemy_hp_bar = hp_bar
		enemy_hp_label = hp_label
	return panel


func _build_hand_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = 255
	panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color("#17152A"), Color("#453D61"), 2)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	margin.add_child(content)

	var hand_title := Label.new()
	hand_title.text = "YOUR HAND"
	hand_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_title.add_theme_font_size_override("font_size", 15)
	hand_title.add_theme_color_override("font_color", Color("#F3D77B"))
	content.add_child(hand_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)

	hand = CardHand.new()
	hand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand.add_theme_constant_override("separation", 10)
	hand.alignment = BoxContainer.ALIGNMENT_CENTER
	hand.card_dropped.connect(_on_card_dropped)
	scroll.add_child(hand)
	return panel


func _build_footer() -> Control:
	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 48
	footer.add_theme_constant_override("separation", 14)

	energy_label = Label.new()
	energy_label.custom_minimum_size.x = 170
	energy_label.add_theme_font_size_override("font_size", 17)
	energy_label.add_theme_color_override("font_color", Color("#83E4D1"))
	footer.add_child(energy_label)

	message_label = Label.new()
	message_label.text = "Select or reorder cards. Combat actions are coming in later tasks."
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 13)
	message_label.add_theme_color_override("font_color", Color("#C8BDE2"))
	footer.add_child(message_label)

	var end_turn_button := Button.new()
	end_turn_button.text = "END TURN"
	end_turn_button.custom_minimum_size = Vector2(170, 44)
	end_turn_button.add_theme_font_size_override("font_size", 17)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	footer.add_child(end_turn_button)
	return footer


func _populate_hand(starting_deck: Array) -> void:
	for index in range(STARTING_HAND_SIZE):
		var card_data := starting_deck[index] as CardData
		if card_data == null:
			push_error("The selected character's starter deck contains an invalid card resource.")
			return

		var card := CARD_SCENE.instantiate() as GameCard
		hand.add_child(card)
		card.set_card_data(card_data)
		card.card_clicked.connect(_on_card_clicked)


func _update_player_status() -> void:
	var current_hp := int(GameState.get("player_hp"))
	var max_hp := int(GameState.get("max_player_hp"))
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = current_hp
	player_hp_label.text = "%d / %d HP" % [current_hp, max_hp]

	var current_energy := int(GameState.get("energy"))
	var max_energy := int(GameState.get("max_energy"))
	energy_label.text = "ENERGY  %d / %d" % [current_energy, max_energy]

	enemy_hp_bar.max_value = ENEMY_MAX_HP
	enemy_hp_bar.value = ENEMY_MAX_HP
	enemy_hp_label.text = "%d / %d HP" % [ENEMY_MAX_HP, ENEMY_MAX_HP]


func _style_progress_bar(progress_bar: ProgressBar, fill_color: Color) -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#39334F")
	background.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(4)
	progress_bar.add_theme_stylebox_override("background", background)
	progress_bar.add_theme_stylebox_override("fill", fill)


func _make_panel_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(10)
	return style


func _on_card_clicked(card: GameCard) -> void:
	var card_name := card.card_data.card_name if card.card_data != null else "Unknown Card"
	message_label.text = "Selected: %s" % card_name


func _on_card_dropped(card: GameCard) -> void:
	var card_name := card.card_data.card_name if card.card_data != null else "Unknown Card"
	message_label.text = "Reordered: %s" % card_name


func _on_end_turn_pressed() -> void:
	message_label.text = "Turn and enemy actions will be implemented in Task 07."


func _on_leave_battle_pressed() -> void:
	GameState.set("is_in_combat", false)
	SceneManager.change_scene_to(MAIN_MENU_SCENE)
