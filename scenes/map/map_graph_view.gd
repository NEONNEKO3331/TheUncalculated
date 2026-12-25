extends Control

signal node_selected(node_id: String)

const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")
const MapRunDataScript = preload("res://scripts/roguelike/map_run_data.gd")

const VIEW_WIDTH: float = 1100.0
const TOP_MARGIN: float = 58.0
const ROW_SPACING: float = 124.0
const NODE_SIZE: Vector2 = Vector2(132, 62)
const ROW_COUNT: int = 9

var map_run: MapRunDataScript
var node_positions: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(VIEW_WIDTH, TOP_MARGIN + ROW_SPACING * ROW_COUNT)
	_rebuild_nodes()


func refresh() -> void:
	_rebuild_nodes()


func _rebuild_nodes() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	node_positions.clear()
	if map_run == null:
		return

	for floor_index in range(ROW_COUNT):
		var floor_nodes := map_run.get_nodes_on_floor(floor_index)
		if floor_nodes.is_empty():
			continue
		var floor_label := Label.new()
		floor_label.text = "BOSS" if floor_index == ROW_COUNT - 1 else "FLOOR %d" % (floor_index + 1)
		floor_label.position = Vector2(8, TOP_MARGIN + floor_index * ROW_SPACING - 14)
		floor_label.add_theme_font_size_override("font_size", 12)
		floor_label.add_theme_color_override("font_color", Color("#A99ACD"))
		add_child(floor_label)

		for map_node in floor_nodes:
			node_positions[map_node.node_id] = _get_node_position(map_node, floor_nodes.size())

	for map_node in map_run.nodes:
		var node_button := Button.new()
		node_button.text = _get_node_label(map_node)
		node_button.custom_minimum_size = NODE_SIZE
		node_button.size = NODE_SIZE
		node_button.position = node_positions[map_node.node_id] - NODE_SIZE / 2.0
		node_button.disabled = not map_run.can_select_node(map_node.node_id)
		node_button.tooltip_text = _get_node_description(map_node)
		node_button.add_theme_font_size_override("font_size", 12)
		node_button.add_theme_color_override(
			"font_color",
			Color("#80E6C0") if map_node.is_completed else Color("#F3D77B")
		)
		node_button.pressed.connect(_on_node_button_pressed.bind(map_node.node_id))
		add_child(node_button)

	queue_redraw()


func _draw() -> void:
	if map_run == null:
		return
	for map_node in map_run.nodes:
		if not node_positions.has(map_node.node_id):
			continue
		for connected_node_id in map_node.connected_node_ids:
			if not node_positions.has(connected_node_id):
				continue
			var line_color := Color("#51456F")
			if map_run.can_select_node(connected_node_id):
				line_color = Color("#80E6C0")
			draw_line(
				node_positions[map_node.node_id],
				node_positions[connected_node_id],
				line_color,
				3.0,
				true
			)


func _get_node_position(map_node: MapNodeDataScript, floor_width: int) -> Vector2:
	var x_position := VIEW_WIDTH / 2.0
	if floor_width > 1:
		var horizontal_span := VIEW_WIDTH * 0.64
		var left_edge := (VIEW_WIDTH - horizontal_span) / 2.0
		x_position = left_edge + horizontal_span * float(map_node.column_index) / float(floor_width - 1)
	return Vector2(x_position, TOP_MARGIN + map_node.floor_index * ROW_SPACING)


func _get_node_label(map_node: MapNodeDataScript) -> String:
	if map_node.is_completed:
		return "%s\nDONE" % _get_node_type_label(map_node.node_type)
	return "%s\nF%d" % [_get_node_type_label(map_node.node_type), map_node.floor_index + 1]


func _get_node_description(map_node: MapNodeDataScript) -> String:
	return "%s · Floor %d" % [_get_node_type_label(map_node.node_type), map_node.floor_index + 1]


func _get_node_type_label(node_type: int) -> String:
	match node_type:
		MapNodeDataScript.NodeType.NORMAL_BATTLE:
			return "BATTLE"
		MapNodeDataScript.NodeType.ELITE_BATTLE:
			return "ELITE"
		MapNodeDataScript.NodeType.BOSS:
			return "BOSS"
		MapNodeDataScript.NodeType.EVENT:
			return "EVENT"
		MapNodeDataScript.NodeType.SHOP:
			return "SHOP"
		MapNodeDataScript.NodeType.REST:
			return "REST"
		MapNodeDataScript.NodeType.DECK_MANAGEMENT:
			return "DECK"
	return "UNKNOWN"


func _on_node_button_pressed(node_id: String) -> void:
	node_selected.emit(node_id)
