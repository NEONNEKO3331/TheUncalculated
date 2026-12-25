extends Resource
class_name MapRunData

const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")

@export var nodes: Array[MapNodeDataScript] = []
@export var active_node_id: String = ""
@export var seed_value: int = 0
@export var service_node_count: int = 0


func get_node_by_id(node_id: String) -> MapNodeDataScript:
	for map_node in nodes:
		if map_node.node_id == node_id:
			return map_node
	return null


func get_nodes_on_floor(floor_index: int) -> Array[MapNodeDataScript]:
	var floor_nodes: Array[MapNodeDataScript] = []
	for map_node in nodes:
		if map_node.floor_index == floor_index:
			floor_nodes.append(map_node)
	return floor_nodes


func get_available_nodes() -> Array[MapNodeDataScript]:
	if active_node_id.is_empty():
		var starting_nodes: Array[MapNodeDataScript] = []
		for map_node in nodes:
			if map_node.floor_index == 0:
				starting_nodes.append(map_node)
		return starting_nodes

	var active_node := get_node_by_id(active_node_id)
	if active_node == null:
		return []
	if not active_node.is_completed:
		return [active_node]

	var next_nodes: Array[MapNodeDataScript] = []
	for next_node_id in active_node.connected_node_ids:
		var next_node := get_node_by_id(next_node_id)
		if next_node != null and not next_node.is_visited:
			next_nodes.append(next_node)
	return next_nodes


func can_select_node(node_id: String) -> bool:
	for available_node in get_available_nodes():
		if available_node.node_id == node_id:
			return true
	return false


func complete_active_node() -> bool:
	var active_node := get_node_by_id(active_node_id)
	if active_node == null or not active_node.is_visited or active_node.is_completed:
		return false
	active_node.is_completed = true
	return true


func is_run_complete() -> bool:
	var active_node := get_node_by_id(active_node_id)
	return (
		active_node != null
		and active_node.node_type == MapNodeDataScript.NodeType.BOSS
		and active_node.is_completed
	)
