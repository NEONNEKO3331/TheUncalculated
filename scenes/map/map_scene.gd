extends Control

const MAIN_MENU_SCENE: String = "res://scenes/main_menu/main_menu.tscn"
const BATTLE_SCENE: String = "res://scenes/battle/battle_scene.tscn"
const SERVICE_SCENE: String = "res://scenes/map/map_service_scene.tscn"
const DECK_MANAGEMENT_SCENE: String = "res://scenes/deck_upgrade/deck_upgrade.tscn"
const MAP_GRAPH_SCENE: PackedScene = preload("res://scenes/map/map_graph_view.tscn")
const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")

var map_graph: Control
var run_status_label: Label
var prompt_label: Label


func _ready() -> void:
	if GameState.selected_character == null:
		push_error("The Map requires a selected character.")
		SceneManager.change_scene_to(MAIN_MENU_SCENE)
		return
	if GameState.map_run == null and not GameState.begin_map_run():
		push_error("The Map could not initialize this run.")
		SceneManager.change_scene_to(MAIN_MENU_SCENE)
		return
	_build_interface()
	_refresh_map()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#17112D")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "CHOOSE YOUR PATH"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#F3D77B"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	run_status_label = Label.new()
	run_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	run_status_label.add_theme_font_size_override("font_size", 16)
	run_status_label.add_theme_color_override("font_color", Color("#80E6C0"))
	header.add_child(run_status_label)

	var hud_space := Control.new()
	hud_space.custom_minimum_size.x = 180
	header.add_child(hud_space)

	var map_scroll := ScrollContainer.new()
	map_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	map_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(map_scroll)

	map_graph = MAP_GRAPH_SCENE.instantiate() as Control
	map_graph.set("map_run", GameState.map_run)
	map_graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_graph.connect("node_selected", _on_map_node_selected)
	map_scroll.add_child(map_graph)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_color_override("font_color", Color("#D0C5E8"))
	layout.add_child(prompt_label)

	var leave_button := Button.new()
	leave_button.text = "END RUN"
	leave_button.custom_minimum_size = Vector2(160, 42)
	leave_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave_button.pressed.connect(_on_end_run_pressed)
	layout.add_child(leave_button)


func _refresh_map() -> void:
	map_graph.call("refresh")
	run_status_label.text = "HP %d/%d    FLOOR %d" % [
		GameState.player_hp,
		GameState.max_player_hp,
		GameState.current_floor
	]
	if GameState.map_run.is_run_complete():
		prompt_label.text = "BOSS DEFEATED · RUN COMPLETE"
	elif GameState.map_run.active_node_id.is_empty():
		prompt_label.text = "Choose any connected node on Floor 1."
	else:
		var active_node := GameState.map_run.get_node_by_id(GameState.map_run.active_node_id)
		if active_node != null and active_node.is_completed:
			prompt_label.text = "Choose a connected node to continue."
		else:
			prompt_label.text = "Complete the active node to unlock its connected paths."


func _on_map_node_selected(node_id: String) -> void:
	if not GameState.select_map_node(node_id):
		_refresh_map()
		return
	var map_node := GameState.map_run.get_node_by_id(node_id)
	if map_node == null:
		push_error("The selected map node could not be found.")
		return
	match map_node.node_type:
		MapNodeDataScript.NodeType.NORMAL_BATTLE, \
		MapNodeDataScript.NodeType.ELITE_BATTLE, \
		MapNodeDataScript.NodeType.BOSS:
			SceneManager.change_scene_to(BATTLE_SCENE)
		MapNodeDataScript.NodeType.SHOP, \
		MapNodeDataScript.NodeType.REST:
			SceneManager.change_scene_to(SERVICE_SCENE)
		MapNodeDataScript.NodeType.DECK_MANAGEMENT:
			SceneManager.change_scene_to(DECK_MANAGEMENT_SCENE)
		MapNodeDataScript.NodeType.EVENT:
			_show_event_placeholder(node_id)
		_:
			push_error("The selected map node has an unsupported type.")


func _show_event_placeholder(node_id: String) -> void:
	var event_dialog := AcceptDialog.new()
	event_dialog.title = "AN UNFAMILIAR SIGN"
	event_dialog.dialog_text = "This event site is recorded. Event choices arrive in Task 12."
	event_dialog.confirmed.connect(_complete_event_node.bind(node_id))
	add_child(event_dialog)
	event_dialog.popup_centered()


func _complete_event_node(node_id: String) -> void:
	if GameState.map_run.active_node_id != node_id or not GameState.complete_active_map_node():
		push_error("The event map node could not be completed.")
		return
	_refresh_map()


func _on_end_run_pressed() -> void:
	SceneManager.change_scene_to(MAIN_MENU_SCENE)
