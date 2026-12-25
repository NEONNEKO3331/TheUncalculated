extends SceneTree

const MapGeneratorScript = preload("res://scripts/roguelike/map_generator.gd")
const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")

var failure_count: int = 0


func _initialize() -> void:
	_test_map_constraints_across_seeds()
	_test_deterministic_seed()
	if failure_count == 0:
		print("Map generation tests passed.")
	quit(failure_count)


func _test_map_constraints_across_seeds() -> void:
	for seed_value in range(100):
		var map_run = MapGeneratorScript.new().generate(seed_value)
		_assert(
			map_run.service_node_count >= 4 and map_run.service_node_count <= 7,
			"Each run should generate four to seven service nodes."
		)
		_assert(
			map_run.get_nodes_on_floor(8).size() == 1
			and map_run.get_nodes_on_floor(8)[0].node_type == MapNodeDataScript.NodeType.BOSS,
			"The Boss should occupy the final row after eight regular floors."
		)
		_assert(map_run.get_nodes_on_floor(0).size() >= 2, "The first floor should contain a choice.")

		var service_counts: Dictionary = {}
		var has_elite := false
		var has_event := false
		for floor_index in range(8):
			var floor_nodes = map_run.get_nodes_on_floor(floor_index)
			_assert(
				floor_nodes.size() >= 2 and floor_nodes.size() <= 4,
				"Each regular floor should contain two to four nodes."
			)
			for map_node in floor_nodes:
				if map_node.node_type >= MapNodeDataScript.NodeType.SHOP:
					service_counts[map_node.node_type] = int(service_counts.get(map_node.node_type, 0)) + 1
					_assert(floor_index >= 2, "The first two floors must not contain service reward nodes.")
				has_elite = has_elite or map_node.node_type == MapNodeDataScript.NodeType.ELITE_BATTLE
				has_event = has_event or map_node.node_type == MapNodeDataScript.NodeType.EVENT
				_check_connections(map_run, map_node)

		_assert(
			service_counts.size() == 3,
			"Each map should include deck, shop, and rest service nodes."
		)
		_assert(has_elite, "Each map should include an Elite battle.")
		_assert(has_event, "Each map should include an Event node.")
		_assert_all_nodes_reachable(map_run)


func _test_deterministic_seed() -> void:
	var generator := MapGeneratorScript.new()
	var first = generator.generate(987654)
	var second = generator.generate(987654)
	_assert(first.nodes.size() == second.nodes.size(), "A seed should generate a stable node count.")
	for index in range(first.nodes.size()):
		_assert(
			first.nodes[index].node_type == second.nodes[index].node_type
			and first.nodes[index].connected_node_ids == second.nodes[index].connected_node_ids,
			"A seed should reproduce node types and connections."
		)


func _check_connections(map_run, map_node) -> void:
	for connected_node_id in map_node.connected_node_ids:
		var connected_node = map_run.get_node_by_id(connected_node_id)
		_assert(connected_node != null, "Every connection should reference an existing node.")
		if connected_node != null:
			_assert(
				connected_node.floor_index == map_node.floor_index + 1,
				"Connections should advance by exactly one floor."
			)


func _assert_all_nodes_reachable(map_run) -> void:
	var reachable: Dictionary = {}
	var pending: Array = map_run.get_nodes_on_floor(0).duplicate()
	while not pending.is_empty():
		var map_node = pending.pop_front()
		if reachable.has(map_node.node_id):
			continue
		reachable[map_node.node_id] = true
		for connected_node_id in map_node.connected_node_ids:
			pending.append(map_run.get_node_by_id(connected_node_id))
	_assert(reachable.size() == map_run.nodes.size(), "Every node should be reachable from a start node.")


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
