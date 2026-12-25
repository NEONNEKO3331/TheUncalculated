extends Control

const CharacterDataScript = preload("res://scripts/characters/character_data.gd")


func _ready() -> void:
    _build_interface()


func _build_interface() -> void:
    # Create background
    var background := ColorRect.new()
    background.color = Color("#21183A")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    # Create main container
    var container := VBoxContainer.new()
    container.alignment = BoxContainer.ALIGNMENT_CENTER
    container.add_theme_constant_override("separation", 24)
    container.set_anchors_preset(Control.PRESET_CENTER)
    container.position = Vector2(-300, -140)
    container.size = Vector2(600, 280)
    add_child(container)

    # Page title
    var title := Label.new()
    title.text = "WELCOME TO THE UNKNOWN"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color("#F3D77B"))
    container.add_child(title)

    # Description
    var description := Label.new()
    description.text = "Your chosen character is ready.\n\nYour mathematical adventure begins here."
    description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    description.add_theme_font_size_override("font_size", 18)
    description.add_theme_color_override("font_color", Color("#D0C5E8"))
    container.add_child(description)

    # Display player data
    var player_info := Label.new()
    player_info.text = "HP: %d / %d    Energy: %d    Gold: %d" % [
        GameState.player_hp,
        GameState.max_player_hp,
        GameState.energy,
        GameState.gold
    ]
    player_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_info.add_theme_font_size_override("font_size", 18)
    player_info.add_theme_color_override("font_color", Color("#80E6C0"))
    container.add_child(player_info)

    var selected_character: CharacterDataScript = GameState.get("selected_character")
    var starting_deck: Array = GameState.get("starting_deck")
    var character_info := Label.new()
    if selected_character != null:
        character_info.text = "%s — %s\nAbility: %s\nStarting deck: %d cards" % [
            selected_character.character_name,
            selected_character.character_title,
            selected_character.ability_name,
            starting_deck.size()
        ]
    else:
        character_info.text = "No character selected"
    character_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    character_info.add_theme_font_size_override("font_size", 16)
    character_info.add_theme_color_override("font_color", Color("#F3D77B"))
    container.add_child(character_info)

    # Back button
    var back_button := Button.new()
    back_button.text = "BACK TO MAIN MENU"
    back_button.custom_minimum_size = Vector2(280, 50)
    back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    back_button.pressed.connect(_on_back_pressed)
    container.add_child(back_button)


func _on_back_pressed() -> void:
    SceneManager.change_scene_to(
        "res://scenes/main_menu/main_menu.tscn"
    )
