extends Control

const MAIN_MENU_SCENE: String = "res://scenes/main_menu/main_menu.tscn"
const BATTLE_REWARD_SCENE: String = "res://scenes/rewards/battle_reward_scene.tscn"
const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const CARD_DATABASE = preload("res://resources/cards/card_database.tres")
const BattleRewardDataScript = preload("res://scripts/rewards/battle_reward_data.gd")
const BattleRewardGeneratorScript = preload("res://scripts/rewards/battle_reward_generator.gd")
const CombatResolverScript = preload("res://scripts/combat/combat_resolver.gd")
const TurnManagerScript = preload("res://scripts/combat/turn_manager.gd")
const StatusEffectManagerScript = preload("res://scripts/combat/status_effect_manager.gd")
const ExpressionEvaluatorScript = preload("res://scripts/combat/expression_evaluator.gd")
const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const BattleBackgroundScript = preload("res://scripts/ui/battle_background.gd")

enum EnemyIntent {
	ATTACK,
	APPLY_WEAK
}

const STARTING_HAND_SIZE: int = 5
const MAX_HAND_SIZE: int = 10
const MAX_RETAINED_CARDS: int = 2
const ENEMY_WEAK_INTERVAL: int = 3
const ENEMY_WEAK_DURATION: int = 2
const ENEMY_NAME: String = "VOID WISP"
const ENEMY_MAX_HP: int = 50
const ENEMY_MIN_ATTACK: int = 5
const ENEMY_MAX_ATTACK: int = 8
const REWARD_DATA_BY_ENEMY_RANK: Dictionary = {
	"normal": preload("res://resources/rewards/normal_battle_reward.tres"),
	"elite": preload("res://resources/rewards/elite_battle_reward.tres"),
	"boss": preload("res://resources/rewards/boss_battle_reward.tres")
}

var selected_character: CharacterDataScript
var combat_resolver: CombatResolverScript
var turn_manager: TurnManagerScript
var player_status_manager: StatusEffectManagerScript
var enemy_status_manager: StatusEffectManagerScript
var enemy_hp: int = ENEMY_MAX_HP
var enemy_intent_damage: int = 0
var enemy_turn_count: int = 0
var enemy_intent_type: EnemyIntent = EnemyIntent.ATTACK
var turn_number: int = 1
var is_retention_phase: bool = false
var battle_finished: bool = false
var player_actor_panel: PanelContainer
var enemy_actor_panel: PanelContainer
var player_hp_bar: ProgressBar
var player_hp_label: Label
var player_status_label: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_label: Label
var enemy_status_label: Label
var enemy_intent_label: Label
var energy_label: Label
var shield_label: Label
var deck_label: Label
var message_label: Label
var expression_label: Label
var play_expression_button: Button
var clear_expression_button: Button
var evaluate_expression_button: Button
var end_turn_button: Button
var hand: CardHand
var selected_cards: Array[GameCard] = []
var retained_cards: Array[GameCard] = []
var expression_cards: Array[CardData] = []


func _ready() -> void:
	selected_character = GameState.get("selected_character") as CharacterDataScript
	if selected_character == null:
		push_error("Battle Scene requires a selected character. Start a new game from the Main Menu.")
		SceneManager.change_scene_to(MAIN_MENU_SCENE)
		return

	var run_deck: Array = GameState.get("run_deck")
	if run_deck.size() < GameState.MINIMUM_RUN_DECK_SIZE:
		push_error("Battle Scene requires at least five cards in the selected character's starting deck.")
		SceneManager.change_scene_to(MAIN_MENU_SCENE)
		return

	GameState.set("is_in_combat", true)
	combat_resolver = CombatResolverScript.new()
	turn_manager = TurnManagerScript.new()
	player_status_manager = StatusEffectManagerScript.new()
	enemy_status_manager = StatusEffectManagerScript.new()
	enemy_hp = ENEMY_MAX_HP
	if not turn_manager.initialize(run_deck):
		push_error("Battle Scene could not initialize the selected character's deck.")
		SceneManager.change_scene_to(MAIN_MENU_SCENE)
		return
	var has_playable_expression := _draw_until_playable_expression()
	_prepare_enemy_intent()
	GameState.reset_energy()
	_build_interface()
	_rebuild_hand_display()
	_update_player_status()
	_update_expression_display()
	if has_playable_expression:
		_set_message("Player Turn 1 · Build expressions or end your turn.", Color("#C8BDE2"))
	else:
		_set_message("No valid expression can be formed from this deck.", Color("#F08B8B"))


func _build_interface() -> void:
	var background := BattleBackgroundScript.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 18)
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

	var hud_space := Control.new()
	hud_space.custom_minimum_size.x = 180
	header.add_child(hud_space)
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
	content.add_theme_constant_override("separation", 6)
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

	var status_label := Label.new()
	status_label.custom_minimum_size.y = 22
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", Color("#C8BDE2"))
	content.add_child(status_label)

	var intent_label: Label
	if not is_player:
		intent_label = Label.new()
		intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		intent_label.add_theme_font_size_override("font_size", 15)
		intent_label.add_theme_color_override("font_color", Color("#F3D77B"))
		content.add_child(intent_label)

	if is_player:
		player_hp_bar = hp_bar
		player_hp_label = hp_label
		player_status_label = status_label
	else:
		enemy_hp_bar = hp_bar
		enemy_hp_label = hp_label
		enemy_status_label = status_label
		enemy_intent_label = intent_label
	return panel


func _build_hand_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = 280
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

	clear_expression_button = Button.new()
	clear_expression_button.text = "CLEAR"
	clear_expression_button.pressed.connect(_on_clear_expression_pressed)
	expression_row.add_child(clear_expression_button)

	evaluate_expression_button = Button.new()
	evaluate_expression_button.text = "EVALUATE"
	evaluate_expression_button.pressed.connect(_on_evaluate_expression_pressed)
	expression_row.add_child(evaluate_expression_button)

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

	deck_label = Label.new()
	deck_label.custom_minimum_size.x = 155
	deck_label.add_theme_font_size_override("font_size", 14)
	deck_label.add_theme_color_override("font_color", Color("#C8BDE2"))
	footer.add_child(deck_label)

	message_label = Label.new()
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 13)
	message_label.add_theme_color_override("font_color", Color("#C8BDE2"))
	footer.add_child(message_label)

	end_turn_button = Button.new()
	end_turn_button.text = "END TURN"
	end_turn_button.custom_minimum_size = Vector2(170, 44)
	end_turn_button.add_theme_font_size_override("font_size", 17)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	footer.add_child(end_turn_button)
	return footer


func _rebuild_hand_display() -> void:
	selected_cards.clear()
	retained_cards.clear()
	expression_cards.clear()
	for child in hand.get_children():
		hand.remove_child(child)
		child.queue_free()

	for card_data in turn_manager.hand:
		var card := CARD_SCENE.instantiate() as GameCard
		hand.add_child(card)
		card.set_card_data(card_data)
		card.card_clicked.connect(_on_card_clicked)
	_update_pile_display()


func _update_player_status() -> void:
	var current_hp := int(GameState.get("player_hp"))
	var max_hp := int(GameState.get("max_player_hp"))
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = current_hp
	player_hp_label.text = "%d / %d HP" % [current_hp, max_hp]
	player_status_label.text = player_status_manager.get_display_text()

	var current_energy := int(GameState.get("energy"))
	var max_energy := int(GameState.get("max_energy"))
	energy_label.text = "ENERGY  %d / %d" % [current_energy, max_energy]
	shield_label.text = "SHIELD  %d" % int(GameState.get("player_shield"))
	_update_pile_display()

	enemy_hp_bar.max_value = ENEMY_MAX_HP
	enemy_hp_bar.value = enemy_hp
	enemy_hp_label.text = "%d / %d HP" % [enemy_hp, ENEMY_MAX_HP]
	enemy_status_label.text = enemy_status_manager.get_display_text()
	if enemy_status_manager.has_effect(StatusEffectManagerScript.Effect.FREEZE):
		enemy_intent_label.text = "FROZEN · ACTION SKIPPED"
	elif enemy_intent_type == EnemyIntent.APPLY_WEAK:
		enemy_intent_label.text = "INTENT · APPLY WEAK %dT" % ENEMY_WEAK_DURATION
	else:
		enemy_intent_label.text = "INTENT · ATTACK %d" % enemy_intent_damage


func _update_pile_display() -> void:
	if deck_label == null or turn_manager == null:
		return
	deck_label.text = "DRAW %d  ·  DISCARD %d" % [
		turn_manager.draw_pile.size(),
		turn_manager.discard_pile.size()
	]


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
	if battle_finished:
		return
	if is_retention_phase:
		_toggle_retained_card(card)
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
	if is_retention_phase or battle_finished:
		return
	if expression_cards.is_empty():
		expression_label.text = "Expression: —"
		play_expression_button.disabled = true
		play_expression_button.text = "PLAY · 1 ENERGY"
		evaluate_expression_button.disabled = false
		_set_message("Click cards in order to build an expression.", Color("#C8BDE2"))
		return

	if (
		expression_cards.size() == 1
		and expression_cards[0].is_skill_card()
	):
		var skill_card := expression_cards[0]
		var skill_is_valid := _is_valid_skill_card(skill_card)
		var current_energy := int(GameState.get("energy"))
		expression_label.text = "Skill: %s" % skill_card.card_name
		play_expression_button.text = "PLAY · %d ENERGY" % skill_card.energy_cost
		play_expression_button.disabled = (
			not skill_is_valid
			or current_energy < skill_card.energy_cost
			or enemy_hp <= 0
		)
		evaluate_expression_button.disabled = true
		if not skill_is_valid:
			_set_message("This skill card has invalid effect data.", Color("#F08B8B"))
		elif current_energy < skill_card.energy_cost:
			_set_message("Not enough Energy to play this skill.", Color("#F08B8B"))
		else:
			_set_message(skill_card.description, Color("#80E6C0"))
		return

	play_expression_button.text = "PLAY · 1 ENERGY"
	evaluate_expression_button.disabled = false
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
	if is_retention_phase or battle_finished:
		return
	if (
		expression_cards.size() == 1
		and expression_cards[0].is_skill_card()
	):
		_set_message("Skill cards are played directly, not evaluated as expressions.", Color("#F3D77B"))
		return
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
	if is_retention_phase or battle_finished:
		return
	if (
		expression_cards.size() == 1
		and expression_cards[0].is_skill_card()
	):
		_play_skill_card()
		return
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

	var used_indices: Array[int] = []
	for card in selected_cards:
		var card_index := hand.get_children().find(card)
		if card_index < 0:
			push_error("A selected card is missing from the hand.")
			return
		used_indices.append(card_index)
	if not turn_manager.discard_hand_indices(used_indices):
		push_error("The selected cards could not be moved to the discard pile.")
		return

	var expression_text := _format_expression()
	var expression_result := int(evaluation["value"])
	GameState.set("energy", outcome["energy_remaining"])
	GameState.set(
		"player_shield",
		int(GameState.get("player_shield")) + int(outcome["shield_gained"])
	)
	var damage := player_status_manager.modify_outgoing_damage(int(outcome["damage"]))
	damage = enemy_status_manager.modify_incoming_damage(damage)
	enemy_hp = maxi(enemy_hp - damage, 0)
	_update_player_status()
	_play_combat_animations(damage)

	expression_label.text = "Expression: %s = %d" % [expression_text, expression_result]
	var feedback := "Damage %d · Shield +%d" % [damage, int(outcome["shield_gained"])]
	var combo_effects: Array[String] = outcome["combo_effects"]
	for combo_effect in combo_effects:
		feedback += " · " + combo_effect
	if player_status_manager.has_effect(StatusEffectManagerScript.Effect.WEAK):
		feedback += " · Weak reduced your damage"
	if enemy_status_manager.has_effect(StatusEffectManagerScript.Effect.VULNERABLE):
		feedback += " · Vulnerable increased enemy damage taken"
	_set_message(feedback, Color("#80E6C0"))

	_consume_selected_cards()
	_update_pile_display()
	play_expression_button.disabled = true
	if enemy_hp == 0:
		_finish_battle(true)


func _play_skill_card() -> void:
	if selected_cards.size() != 1 or expression_cards.size() != 1:
		_set_message("Select one skill card at a time.", Color("#F08B8B"))
		return

	var skill_card := expression_cards[0]
	if not _is_valid_skill_card(skill_card):
		push_error("A selected skill card has invalid effect data.")
		_set_message("This skill card cannot be played.", Color("#F08B8B"))
		return

	var current_energy := int(GameState.get("energy"))
	if current_energy < skill_card.energy_cost:
		_set_message("Not enough Energy to play this skill.", Color("#F08B8B"))
		return

	var card_index := hand.get_children().find(selected_cards[0])
	if card_index < 0:
		push_error("The selected skill card is missing from the hand.")
		return
	if not turn_manager.discard_hand_indices([card_index]):
		push_error("The selected skill card could not be moved to the discard pile.")
		return
	if not _apply_skill_card_effect(skill_card):
		push_error("The selected skill card effect could not be applied.")
		return

	GameState.set("energy", current_energy - skill_card.energy_cost)
	var played_card_name := skill_card.card_name
	_update_player_status()
	_consume_selected_cards()
	_update_pile_display()
	_update_expression_display()
	_set_message("Played %s." % played_card_name, Color("#80E6C0"))


func _is_valid_skill_card(skill_card: CardData) -> bool:
	if skill_card.energy_cost < 0:
		return false
	if skill_card.has_skill_effect("APPLY_BURN") or skill_card.has_skill_effect("GAIN_SHIELD"):
		return skill_card.skill_value > 0
	if skill_card.has_skill_effect("APPLY_VULNERABLE"):
		return skill_card.skill_duration > 0
	return skill_card.has_skill_effect("FREEZE_ENEMY")


func _apply_skill_card_effect(skill_card: CardData) -> bool:
	if skill_card.has_skill_effect("APPLY_BURN"):
		return enemy_status_manager.apply_effect(
			StatusEffectManagerScript.Effect.BURN,
			skill_card.skill_value,
			skill_card.skill_duration
		)
	if skill_card.has_skill_effect("APPLY_VULNERABLE"):
		return enemy_status_manager.apply_effect(
			StatusEffectManagerScript.Effect.VULNERABLE,
			1,
			skill_card.skill_duration
		)
	if skill_card.has_skill_effect("GAIN_SHIELD"):
		GameState.set(
			"player_shield",
			int(GameState.get("player_shield")) + skill_card.skill_value
		)
		return true
	if skill_card.has_skill_effect("FREEZE_ENEMY"):
		return enemy_status_manager.apply_effect(StatusEffectManagerScript.Effect.FREEZE)
	return false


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
		elif card.card_type == CardData.CardType.MODIFIER:
			parts.append("×%d RESULT" % card.result_multiplier)
		elif card.is_skill_card():
			parts.append(card.card_name)
		else:
			parts.append(card.operator_symbol)
	return " ".join(parts)


func _set_message(text: String, color: Color) -> void:
	message_label.text = text
	message_label.add_theme_color_override("font_color", color)


func _on_card_dropped(card: GameCard) -> void:
	var current_order: Array[CardData] = []
	for child in hand.get_children():
		var hand_card := child as GameCard
		if hand_card == null or hand_card.card_data == null:
			push_error("The hand contains an invalid card after reordering.")
			return
		current_order.append(hand_card.card_data)
	if not turn_manager.set_hand_order(current_order):
		push_error("The reordered hand could not be synchronized with the draw pile.")

	var card_name := card.card_data.card_name if card.card_data != null else "Unknown Card"
	_set_message("Reordered: %s" % card_name, Color("#C8BDE2"))


func _on_end_turn_pressed() -> void:
	if battle_finished:
		_on_leave_battle_pressed()
		return
	if not is_retention_phase:
		_begin_retention_phase()
		return
	_finish_player_turn()


func _begin_retention_phase() -> void:
	_clear_expression_selection()
	is_retention_phase = true
	retained_cards.clear()
	end_turn_button.text = "CONFIRM TURN"
	clear_expression_button.disabled = true
	evaluate_expression_button.disabled = true
	play_expression_button.disabled = true
	expression_label.text = "Keep up to 2 cards for your next turn."
	_set_message("Click up to two cards to keep, then confirm the turn.", Color("#F3D77B"))


func _toggle_retained_card(card: GameCard) -> void:
	if card.is_selected:
		if retained_cards.size() >= MAX_RETAINED_CARDS:
			card.is_selected = false
			card._update_card_style()
			_set_message("You can keep no more than two cards.", Color("#F08B8B"))
			return
		retained_cards.append(card)
	else:
		var retained_index := retained_cards.find(card)
		if retained_index >= 0:
			retained_cards.remove_at(retained_index)
	var names := PackedStringArray()
	for retained_card in retained_cards:
		names.append(retained_card.card_data.card_name)
	var retained_summary := ", ".join(names) if not names.is_empty() else "none"
	_set_message(
		"Keeping %d / %d cards: %s" % [
			retained_cards.size(),
			MAX_RETAINED_CARDS,
			retained_summary
		],
		Color("#C8BDE2")
	)


func _finish_player_turn() -> void:
	var retained_indices: Array[int] = []
	for retained_card in retained_cards:
		var card_index := hand.get_children().find(retained_card)
		if card_index < 0:
			push_error("A retained card is missing from the hand.")
			return
		retained_indices.append(card_index)
	if not turn_manager.end_player_turn(retained_indices, MAX_RETAINED_CARDS):
		_set_message("Could not retain these cards. Please choose up to two cards again.", Color("#F08B8B"))
		return

	is_retention_phase = false
	end_turn_button.text = "END TURN"
	clear_expression_button.disabled = false
	evaluate_expression_button.disabled = false
	_rebuild_hand_display()
	_process_player_turn_end()
	if battle_finished:
		return
	_perform_enemy_turn()
	if battle_finished:
		return
	_begin_player_turn()


func _process_player_turn_end() -> void:
	var burn_damage := player_status_manager.process_turn_end()
	if burn_damage > 0:
		GameState.call("take_damage", burn_damage)
	_update_player_status()
	if int(GameState.get("player_hp")) <= 0:
		_finish_battle(false)
	elif burn_damage > 0:
		_set_message("Burn deals %d damage at the end of your turn." % burn_damage, Color("#F08B8B"))


func _perform_enemy_turn() -> void:
	var poison_damage := enemy_status_manager.process_turn_start()
	enemy_hp = maxi(enemy_hp - poison_damage, 0)
	if enemy_hp == 0:
		_update_player_status()
		_finish_battle(true)
		return

	var current_shield := int(GameState.get("player_shield"))
	var absorbed_damage := 0
	var hp_damage := 0
	var resolved_attack_damage := 0
	var action_feedback: String
	if enemy_status_manager.consume_freeze():
		action_feedback = "Void Wisp is Frozen; its action is skipped."
	elif enemy_intent_type == EnemyIntent.APPLY_WEAK:
		if not player_status_manager.apply_effect(
			StatusEffectManagerScript.Effect.WEAK,
			1,
			ENEMY_WEAK_DURATION
		):
			push_error("Void Wisp could not apply Weak to the player.")
			return
		action_feedback = "Void Wisp applies Weak for %d turns." % ENEMY_WEAK_DURATION
	else:
		resolved_attack_damage = enemy_status_manager.modify_outgoing_damage(enemy_intent_damage)
		resolved_attack_damage = player_status_manager.modify_incoming_damage(resolved_attack_damage)
		var incoming: Dictionary = combat_resolver.resolve_incoming_damage(
			resolved_attack_damage,
			current_shield
		)
		absorbed_damage = int(incoming["shield_absorbed"])
		hp_damage = int(incoming["hp_damage"])
		GameState.set("player_shield", int(incoming["shield_remaining"]))
		GameState.call("take_damage", hp_damage)
		action_feedback = "Void Wisp attacks for %d · Shield blocks %d · HP -%d" % [
			resolved_attack_damage,
			absorbed_damage,
			hp_damage
		]

	var enemy_tween := create_tween()
	enemy_tween.tween_property(enemy_actor_panel, "scale", Vector2(1.05, 1.05), 0.08)
	enemy_tween.tween_property(enemy_actor_panel, "scale", Vector2.ONE, 0.12)
	if hp_damage > 0:
		var player_tween := create_tween()
		player_tween.tween_property(player_actor_panel, "modulate", Color("#FFAAAA"), 0.08)
		player_tween.tween_property(player_actor_panel, "modulate", Color.WHITE, 0.18)

	enemy_turn_count += 1
	var burn_damage := enemy_status_manager.process_turn_end()
	enemy_hp = maxi(enemy_hp - burn_damage, 0)
	_update_player_status()
	if int(GameState.get("player_hp")) <= 0:
		_finish_battle(false)
		return
	if enemy_hp == 0:
		_finish_battle(true)
		return
	if burn_damage > 0:
		action_feedback += " · Burn deals %d damage" % burn_damage
	_set_message(action_feedback, Color("#F08B8B") if hp_damage > 0 else Color("#83E4D1"))


func _begin_player_turn() -> void:
	turn_number += 1
	GameState.set("player_shield", 0)
	GameState.reset_energy()
	combat_resolver.reset_combo_chain()
	var poison_damage := player_status_manager.process_turn_start()
	if poison_damage > 0:
		GameState.call("take_damage", poison_damage)
		_update_player_status()
	if int(GameState.get("player_hp")) <= 0:
		_finish_battle(false)
		return
	turn_manager.draw_to_hand(STARTING_HAND_SIZE, MAX_HAND_SIZE)
	var has_playable_expression := _draw_until_playable_expression()
	_prepare_enemy_intent()
	_rebuild_hand_display()
	_update_player_status()
	_update_expression_display()
	var turn_message := "Player Turn %d · Energy restored · Drawn to five cards." % turn_number
	if poison_damage > 0:
		turn_message += " Poison deals %d damage." % poison_damage
	if not has_playable_expression:
		turn_message = "No valid expression can be formed from this deck."
	_set_message(turn_message, Color("#F08B8B") if poison_damage > 0 else Color("#C8BDE2"))


func _draw_until_playable_expression() -> bool:
	while not ExpressionEvaluatorScript.can_form_expression(turn_manager.hand):
		if turn_manager.hand.size() >= MAX_HAND_SIZE:
			return false
		var next_hand_size := turn_manager.hand.size() + 1
		if turn_manager.draw_to_hand(next_hand_size, MAX_HAND_SIZE) == 0:
			return false
	return true


func _prepare_enemy_intent() -> void:
	if enemy_status_manager != null and enemy_status_manager.has_effect(
		StatusEffectManagerScript.Effect.FREEZE
	):
		enemy_intent_type = EnemyIntent.ATTACK
	elif (enemy_turn_count + 1) % ENEMY_WEAK_INTERVAL == 0:
		enemy_intent_type = EnemyIntent.APPLY_WEAK
	else:
		enemy_intent_type = EnemyIntent.ATTACK
	enemy_intent_damage = randi_range(ENEMY_MIN_ATTACK, ENEMY_MAX_ATTACK)


func _clear_expression_selection() -> void:
	for card in selected_cards:
		card.is_selected = false
		card._update_card_style()
	selected_cards.clear()
	expression_cards.clear()


func _finish_battle(victory: bool) -> void:
	if battle_finished:
		return
	battle_finished = true
	is_retention_phase = false
	GameState.set("is_in_combat", false)
	end_turn_button.text = "RETURN TO MENU"
	clear_expression_button.disabled = true
	evaluate_expression_button.disabled = true
	play_expression_button.disabled = true
	for child in hand.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if victory:
		if _prepare_battle_rewards():
			end_turn_button.text = "CLAIM REWARDS"
			_set_message("VICTORY · Void Wisp defeated! Choose a card or skip the card reward.", Color("#80E6C0"))
		else:
			end_turn_button.text = "RETURN TO MENU"
			_set_message("VICTORY · Rewards could not be generated. Return to the Main Menu.", Color("#F3D77B"))
	else:
		_set_message("DEFEAT · You have fallen. Return to the Main Menu.", Color("#F08B8B"))


func _prepare_battle_rewards() -> bool:
	var reward_data := REWARD_DATA_BY_ENEMY_RANK.get(GameState.current_enemy_rank) as BattleRewardDataScript
	if reward_data == null:
		push_error("No battle reward configuration exists for enemy rank: %s." % GameState.current_enemy_rank)
		return false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var reward_generator := BattleRewardGeneratorScript.new()
	var generated_rewards: Dictionary = reward_generator.generate(
		reward_data,
		CARD_DATABASE,
		selected_character.character_id,
		rng
	)
	if not bool(generated_rewards.get("success", false)):
		push_error("Could not generate battle rewards: %s" % generated_rewards.get("error", "Unknown error."))
		return false
	if not GameState.prepare_battle_reward(
		int(generated_rewards["gold"]),
		generated_rewards["cards"]
	):
		return false
	return true


func _on_leave_battle_pressed() -> void:
	GameState.set("is_in_combat", false)
	if GameState.has_pending_card_reward:
		SceneManager.change_scene_to(BATTLE_REWARD_SCENE)
		return
	SceneManager.change_scene_to(MAIN_MENU_SCENE)
