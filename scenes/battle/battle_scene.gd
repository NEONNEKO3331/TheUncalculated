extends Control

const MAIN_MENU_SCENE: String = "res://scenes/main_menu/main_menu.tscn"
const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const CombatResolverScript = preload("res://scripts/combat/combat_resolver.gd")
const ExpressionEvaluatorScript = preload("res://scripts/combat/expression_evaluator.gd")
const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const BattleBackgroundScript = preload("res://scripts/ui/battle_background.gd")
const STARTING_HAND_SIZE: int = 5
const ENEMY_NAME: String = "VOID WISP"
const ENEMY_MAX_HP: int = 50

var selected_character: CharacterDataScript
var combat_resolver: CombatResolverScript
var enemy_hp: int = ENEMY_MAX_HP
var player_actor_panel: PanelContainer
var enemy_actor_panel: PanelContainer
var player_hp_bar: ProgressBar
var player_hp_label: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_label: Label
var energy_label: Label
var shield_label: Label
var message_label: Label
var expression_label: Label
var play_expression_button: Button
var hand: CardHand
var selected_cards: Array[GameCard] = []
var expression_cards: Array[CardData] = []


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
	combat_resolver = CombatResolverScript.new()
	enemy_hp = ENEMY_MAX_HP
	_build_interface()
	_populate_hand(starting_deck)
	_update_player_status()
	_update_expression_display()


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

	player_actor_panel = _build_actor_panel(
		selected_character.character_name,
		selected_character.character_title,
		selected_character.portrait_symbol,
		selected_character.portrait_color,
		selected_character.accent_color,
		true
	)
	battlefield.add_child(player_actor_panel)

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

	enemy_actor_panel = _build_actor_panel(
		ENEMY_NAME,
		"Unstable cosmic anomaly",
		"?",
		Color("#24193D"),
		Color("#C29AFF"),
		false
	)
	battlefield.add_child(enemy_actor_panel)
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
	panel.custom_minimum_size.y = 290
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
	hand_title.text = "YOUR HAND  ·  CLICK CARDS IN EXPRESSION ORDER"
	hand_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_title.add_theme_font_size_override("font_size", 15)
	hand_title.add_theme_color_override("font_color", Color("#F3D77B"))
	content.add_child(hand_title)

	var expression_row := HBoxContainer.new()
	expression_row.add_theme_constant_override("separation", 8)
	content.add_child(expression_row)

	expression_label = Label.new()
	expression_label.text = "Expression: —"
	expression_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	expression_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	expression_label.add_theme_font_size_override("font_size", 14)
	expression_label.add_theme_color_override("font_color", Color("#E7E0F4"))
	expression_row.add_child(expression_label)

	var clear_button := Button.new()
	clear_button.text = "CLEAR"
	clear_button.pressed.connect(_on_clear_expression_pressed)
	expression_row.add_child(clear_button)

	var evaluate_button := Button.new()
	evaluate_button.text = "EVALUATE"
	evaluate_button.pressed.connect(_on_evaluate_expression_pressed)
	expression_row.add_child(evaluate_button)

	play_expression_button = Button.new()
	play_expression_button.text = "PLAY · 1 ENERGY"
	play_expression_button.pressed.connect(_on_play_expression_pressed)
	expression_row.add_child(play_expression_button)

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

	shield_label = Label.new()
	shield_label.custom_minimum_size.x = 110
	shield_label.add_theme_font_size_override("font_size", 15)
	shield_label.add_theme_color_override("font_color", Color("#83E4D1"))
	footer.add_child(shield_label)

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
	var hand_data: Array[CardData] = []
	var number_cards: Array[CardData] = []
	var operator_cards: Array[CardData] = []
	for item in starting_deck:
		var card_data := item as CardData
		if card_data == null:
			push_error("The selected character's starter deck contains an invalid card resource.")
			return
		if card_data.card_type == CardData.CardType.NUMBER and number_cards.size() < 3:
			number_cards.append(card_data)

	for preferred_symbol in ["+", "×", "-", "/", "÷", "*"]:
		for item in starting_deck:
			var card_data := item as CardData
			if (
				card_data != null
				and card_data.card_type == CardData.CardType.OPERATOR
				and card_data.operator_symbol == preferred_symbol
			):
				operator_cards.append(card_data)
				break
		if operator_cards.size() == 2:
			break

	hand_data.append_array(number_cards)
	hand_data.append_array(operator_cards)
	if hand_data.size() != STARTING_HAND_SIZE:
		push_error("The preview hand requires three number cards and two operator cards.")
		return

	for card_data in hand_data:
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
	shield_label.text = "SHIELD  %d" % int(GameState.get("player_shield"))

	enemy_hp_bar.max_value = ENEMY_MAX_HP
	enemy_hp_bar.value = enemy_hp
	enemy_hp_label.text = "%d / %d HP" % [enemy_hp, ENEMY_MAX_HP]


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
	if card.card_data == null:
		return

	if card.is_selected:
		selected_cards.append(card)
		expression_cards.append(card.card_data)
	else:
		var selected_index := selected_cards.find(card)
		if selected_index >= 0:
			selected_cards.remove_at(selected_index)
			expression_cards.remove_at(selected_index)

	_update_expression_display()


func _update_expression_display() -> void:
	if expression_cards.is_empty():
		expression_label.text = "Expression: —"
		play_expression_button.disabled = true
		_set_message("Click cards in order to build an expression.", Color("#C8BDE2"))
		return

	expression_label.text = "Expression: %s" % _format_expression()

	var evaluation := ExpressionEvaluatorScript.evaluate(expression_cards)
	var has_energy := int(GameState.get("energy")) >= CombatResolverScript.EXPRESSION_ENERGY_COST
	play_expression_button.disabled = not evaluation["valid"] or not has_energy or enemy_hp <= 0
	if evaluation["valid"]:
		if not has_energy:
			_set_message("Not enough Energy to play an expression.", Color("#F08B8B"))
		else:
			_set_message("Valid expression. Evaluate it or play it for 1 Energy.", Color("#80E6C0"))
	elif expression_cards.size() < 3:
		_set_message("Incomplete: %s" % evaluation["error"], Color("#F3D77B"))
	else:
		_set_message("Invalid: %s" % evaluation["error"], Color("#F08B8B"))


func _on_evaluate_expression_pressed() -> void:
	var evaluation := ExpressionEvaluatorScript.evaluate(expression_cards)
	if not evaluation["valid"]:
		_set_message("Invalid expression: %s" % evaluation["error"], Color("#F08B8B"))
		return

	expression_label.text = "Expression: %s = %d" % [
		_format_expression(),
		evaluation["value"]
	]
	_set_message("Result: %d. Play the expression to attack for 1 Energy." % evaluation["value"], Color("#80E6C0"))


func _on_play_expression_pressed() -> void:
	var evaluation := ExpressionEvaluatorScript.evaluate(expression_cards)
	if not evaluation["valid"]:
		_set_message("Invalid expression: %s" % evaluation["error"], Color("#F08B8B"))
		return

	var operators: Array[String] = []
	for card in expression_cards:
		if card.card_type == CardData.CardType.OPERATOR:
			operators.append(card.operator_symbol)

	var current_energy := int(GameState.get("energy"))
	var outcome: Dictionary = combat_resolver.resolve_expression(
		int(evaluation["value"]),
		operators,
		current_energy
	)
	if not outcome["success"]:
		_set_message(outcome["error"], Color("#F08B8B"))
		return

	var expression_text := _format_expression()
	var expression_result := int(evaluation["value"])
	GameState.set("energy", outcome["energy_remaining"])
	GameState.set(
		"player_shield",
		int(GameState.get("player_shield")) + int(outcome["shield_gained"])
	)
	var damage := int(outcome["damage"])
	enemy_hp = maxi(enemy_hp - damage, 0)
	_update_player_status()
	_play_combat_animations(damage)

	expression_label.text = "Expression: %s = %d" % [expression_text, expression_result]
	var feedback := "Damage %d · Shield +%d" % [damage, int(outcome["shield_gained"])]
	var combo_effects: Array[String] = outcome["combo_effects"]
	for combo_effect in combo_effects:
		feedback += " · " + combo_effect
	if enemy_hp == 0:
		feedback += " · Void Wisp defeated; battle end flow is Task 07."
	_set_message(feedback, Color("#80E6C0"))

	_consume_selected_cards()
	play_expression_button.disabled = true


func _play_combat_animations(damage: int) -> void:
	var player_tween := create_tween()
	player_tween.tween_property(player_actor_panel, "scale", Vector2(1.05, 1.05), 0.08)
	player_tween.tween_property(player_actor_panel, "scale", Vector2.ONE, 0.12)

	if damage > 0:
		var enemy_tween := create_tween()
		enemy_tween.tween_property(enemy_actor_panel, "modulate", Color("#FFAAAA"), 0.08)
		enemy_tween.tween_property(enemy_actor_panel, "modulate", Color.WHITE, 0.18)


func _consume_selected_cards() -> void:
	for card in selected_cards:
		card.queue_free()
	selected_cards.clear()
	expression_cards.clear()


func _on_clear_expression_pressed() -> void:
	for card in selected_cards:
		card.is_selected = false
		card._update_card_style()
	selected_cards.clear()
	expression_cards.clear()
	_update_expression_display()


func _format_expression() -> String:
	var parts := PackedStringArray()
	for card in expression_cards:
		if card.card_type == CardData.CardType.NUMBER:
			parts.append(str(card.number_value))
		else:
			parts.append(card.operator_symbol)
	return " ".join(parts)


func _set_message(text: String, color: Color) -> void:
	message_label.text = text
	message_label.add_theme_color_override("font_color", color)


func _on_card_dropped(card: GameCard) -> void:
	var card_name := card.card_data.card_name if card.card_data != null else "Unknown Card"
	_set_message("Reordered: %s" % card_name, Color("#C8BDE2"))


func _on_end_turn_pressed() -> void:
	message_label.text = "Turn and enemy actions will be implemented in Task 07."


func _on_leave_battle_pressed() -> void:
	GameState.set("is_in_combat", false)
	SceneManager.change_scene_to(MAIN_MENU_SCENE)
