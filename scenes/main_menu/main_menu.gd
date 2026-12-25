extends Control


const PROTOTYPE_SCENE: String = "res://scenes/prototype_room/prototype_room.tscn"


func _ready() -> void:
    _build_main_menu()


func _build_main_menu() -> void:
    # Create background
    var background := ColorRect.new()
    background.color = Color("#17112D")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    # Create decorative subtitle
    var subtitle := Label.new()
    subtitle.text = "A MATHEMATICAL COSMIC ADVENTURE"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 16)
    subtitle.add_theme_color_override("font_color", Color("#A99ACD"))
    subtitle.set_anchors_preset(Control.PRESET_CENTER_TOP)
    subtitle.position = Vector2(-400, 145)
    subtitle.size = Vector2(800, 40)
    add_child(subtitle)

    # Create main container
    var container := VBoxContainer.new()
    container.alignment = BoxContainer.ALIGNMENT_CENTER
    container.add_theme_constant_override("separation", 20)
    container.set_anchors_preset(Control.PRESET_CENTER)
    container.position = Vector2(-230, -110)
    container.size = Vector2(460, 320)
    add_child(container)

    # Game title
    var title := Label.new()
    title.text = "THE\nUNCALCULATED"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 46)
    title.add_theme_color_override("font_color", Color("#F3D77B"))
    title.custom_minimum_size = Vector2(460, 130)
    container.add_child(title)

    # Game description
    var description := Label.new()
    description.text = "The rules of mathematics are no longer stable..."
    description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    description.add_theme_font_size_override("font_size", 14)
    description.add_theme_color_override("font_color", Color("#C8BDE2"))
    container.add_child(description)

    # New Game button
    var new_game_button := Button.new()
    new_game_button.text = "NEW GAME"
    new_game_button.custom_minimum_size = Vector2(280, 55)
    new_game_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    new_game_button.add_theme_font_size_override("font_size", 20)
    new_game_button.pressed.connect(_on_new_game_pressed)
    container.add_child(new_game_button)

    # Quit button
    var quit_button := Button.new()
    quit_button.text = "QUIT GAME"
    quit_button.custom_minimum_size = Vector2(280, 45)
    quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    quit_button.add_theme_font_size_override("font_size", 16)
    quit_button.pressed.connect(_on_quit_pressed)
    container.add_child(quit_button)

    # Version label
    var version_label := Label.new()
    version_label.text = "DEVELOPMENT BUILD 0.1.0"
    version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    version_label.add_theme_font_size_override("font_size", 12)
    version_label.add_theme_color_override("font_color", Color("#81769E"))
    version_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    version_label.position = Vector2(-200, -45)
    version_label.size = Vector2(400, 30)
    add_child(version_label)


func _on_new_game_pressed() -> void:
    GameState.start_new_run()
    SceneManager.change_scene_to(PROTOTYPE_SCENE)


func _on_quit_pressed() -> void:
    get_tree().quit()
