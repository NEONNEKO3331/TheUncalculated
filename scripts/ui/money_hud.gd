extends CanvasLayer

var gold_label: Label


func _ready() -> void:
	layer = 100
	var gold_panel := PanelContainer.new()
	gold_panel.name = "GoldPanel"
	gold_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	gold_panel.offset_left = -196
	gold_panel.offset_top = 16
	gold_panel.offset_right = -24
	gold_panel.offset_bottom = 60
	gold_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#21183A")
	panel_style.border_color = Color("#F3D77B")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 4
	panel_style.content_margin_bottom = 4
	gold_panel.add_theme_stylebox_override("panel", panel_style)

	gold_label = Label.new()
	gold_label.name = "GoldLabel"
	gold_label.custom_minimum_size = Vector2(148, 28)
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gold_label.add_theme_font_size_override("font_size", 17)
	gold_label.add_theme_color_override("font_color", Color("#F3D77B"))
	gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_panel.add_child(gold_label)
	add_child(gold_panel)

	GameState.gold_changed.connect(_on_gold_changed)
	_on_gold_changed(GameState.gold)


func _on_gold_changed(amount: int) -> void:
	gold_label.text = "GOLD  %d" % amount
