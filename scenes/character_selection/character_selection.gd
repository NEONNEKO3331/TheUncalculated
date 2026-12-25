extends Control

const MAIN_MENU_SCENE: String = "res://scenes/main_menu/main_menu.tscn"
const MAP_SCENE: String = "res://scenes/map/map_scene.tscn"
const CharacterDataScript = preload("res://scripts/characters/character_data.gd")
const CHARACTERS: Array = [
	preload("res://resources/characters/cthugha_girl.tres"),
	preload("res://resources/characters/cthulhu_girl.tres")
]

var selected_character: CharacterDataScript
var character_panels: Array[PanelContainer] = []
var character_buttons: Array[Button] = []
var confirm_button: Button


func _ready() -> void:
	_build_interface()
	_select_character(0)


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#17112D")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "CHOOSE YOUR CHARACTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("#F3D77B"))
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Choose a hero, their ability, and a starting deck."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color("#C8BDE2"))
	layout.add_child(subtitle)

	var character_row := HBoxContainer.new()
	character_row.add_theme_constant_override("separation", 20)
	character_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(character_row)

	for index in range(CHARACTERS.size()):
		character_row.add_child(_build_character_panel(CHARACTERS[index], index))

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 16)
	layout.add_child(button_row)

	var back_button := Button.new()
	back_button.text = "BACK"
	back_button.custom_minimum_size = Vector2(180, 44)
	back_button.pressed.connect(_on_back_pressed)
	button_row.add_child(back_button)

	confirm_button = Button.new()
	confirm_button.text = "BEGIN ADVENTURE"
	confirm_button.custom_minimum_size = Vector2(240, 44)
	confirm_button.add_theme_font_size_override("font_size", 18)
	confirm_button.pressed.connect(_on_confirm_pressed)
	button_row.add_child(confirm_button)


func _build_character_panel(character: CharacterDataScript, index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	character_panels.append(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	margin.add_child(content)

	var portrait := PanelContainer.new()
	portrait.custom_minimum_size = Vector2(0, 86)
	var portrait_style := _make_panel_style(character.portrait_color, character.accent_color, 2)
	portrait.add_theme_stylebox_override("panel", portrait_style)
	var portrait_symbol := Label.new()
	portrait_symbol.text = character.portrait_symbol
	portrait_symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait_symbol.add_theme_font_size_override("font_size", 54)
	portrait_symbol.add_theme_color_override("font_color", character.accent_color)
	portrait.add_child(portrait_symbol)
	content.add_child(portrait)

	var name_label := Label.new()
	name_label.text = character.character_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.add_theme_color_override("font_color", character.accent_color)
	content.add_child(name_label)

	var title_label := Label.new()
	title_label.text = character.character_title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 13)
	title_label.add_theme_color_override("font_color", Color("#A99ACD"))
	content.add_child(title_label)

	var description_label := _make_body_label(character.description)
	content.add_child(description_label)

	var stats_label := _make_body_label("HP: %d    Energy: %d" % [
		character.max_hp,
		character.max_energy
	])
	stats_label.add_theme_color_override("font_color", Color("#80E6C0"))
	content.add_child(stats_label)

	var ability_label := _make_body_label("ABILITY  ·  %s\n%s" % [
		character.ability_name,
		character.ability_description
	])
	ability_label.add_theme_color_override("font_color", Color("#F3D77B"))
	content.add_child(ability_label)

	var deck_label := _make_body_label(_format_starting_deck(character.starting_deck))
	deck_label.add_theme_font_size_override("font_size", 12)
	content.add_child(deck_label)

	var select_button := Button.new()
	select_button.custom_minimum_size.y = 36
	select_button.pressed.connect(_on_character_pressed.bind(index))
	content.add_child(select_button)
	character_buttons.append(select_button)

	return panel


func _make_body_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#D0C5E8"))
	return label


func _format_starting_deck(deck: Array[CardData]) -> String:
	var card_counts: Dictionary = {}
	for card in deck:
		card_counts[card.card_name] = int(card_counts.get(card.card_name, 0)) + 1

	var entries := PackedStringArray()
	for card_name in card_counts:
		entries.append("%d× %s" % [card_counts[card_name], card_name])

	return "STARTING DECK  ·  %d cards\n%s" % [
		deck.size(),
		"  ·  ".join(entries)
	]


func _make_panel_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(10)
	return style


func _select_character(index: int) -> void:
	selected_character = CHARACTERS[index]
	confirm_button.disabled = false

	for panel_index in range(character_panels.size()):
		var character: CharacterDataScript = CHARACTERS[panel_index]
		var is_selected := panel_index == index
		var border_color: Color = character.accent_color if is_selected else Color("#574B72")
		var border_width := 4 if is_selected else 2
		character_panels[panel_index].add_theme_stylebox_override(
			"panel",
			_make_panel_style(Color("#251D3D"), border_color, border_width)
		)
		character_buttons[panel_index].text = "SELECTED" if is_selected else "SELECT"


func _on_character_pressed(index: int) -> void:
	_select_character(index)


func _on_confirm_pressed() -> void:
	if selected_character == null:
		return

	GameState.start_new_run(selected_character)
	if not GameState.begin_map_run():
		push_error("The adventure map could not be started.")
		return
	SceneManager.change_scene_to(MAP_SCENE)


func _on_back_pressed() -> void:
	SceneManager.change_scene_to(MAIN_MENU_SCENE)
