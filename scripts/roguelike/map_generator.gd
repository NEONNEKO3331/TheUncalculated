extends RefCounted

const MapNodeDataScript = preload("res://scripts/roguelike/map_node_data.gd")
const MapRunDataScript = preload("res://scripts/roguelike/map_run_data.gd")

const FLOORS_BEFORE_BOSS: int = 8
const MIN_SERVICE_NODES: int = 4
const MAX_SERVICE_NODES: int = 7


func generate(seed_value: int = -1) -> MapRunDataScript:
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value

	var map_run := MapRunDataScript.new() as MapRunDataScript
	map_run.seed_value = rng.seed
	for floor_index in range(FLOORS_BEFORE_BOSS):
		var row_width := rng.randi_range(2, 4)
		for column_index in range(row_width):
			var map_node := MapNodeDataScript.new() as MapNodeDataScript
			map_node.node_id = "floor_%02d_node_%02d" % [floor_index, column_index]
			map_node.floor_index = floor_index
			map_node.column_index = column_index
			map_node.node_type = MapNodeDataScript.NodeType.NORMAL_BATTLE
			map_run.nodes.append(map_node)

	var boss_node := MapNodeDataScript.new() as MapNodeDataScript
	boss_node.node_id = "floor_%02d_boss" % FLOORS_BEFORE_BOSS
	boss_node.floor_index = FLOORS_BEFORE_BOSS
	boss_node.node_type = MapNodeDataScript.NodeType.BOSS
	map_run.nodes.append(boss_node)

	_assign_service_nodes(map_run, rng)
	_assign_encounter_nodes(map_run, rng)
	_connect_floors(map_run)
	return map_run


func _assign_service_nodes(map_run: MapRunDataScript, rng: RandomNumberGenerator) -> void:
	var candidates: Array[MapNodeDataScript] = []
	for map_node in map_run.nodes:
		if map_node.floor_index >= 2 and map_node.floor_index < FLOORS_BEFORE_BOSS:
			candidates.append(map_node)
	_shuffle(candidates, rng)

	var service_count := rng.randi_range(MIN_SERVICE_NODES, MAX_SERVICE_NODES)
	map_run.service_node_count = service_count
	var service_types: Array[int] = [
		MapNodeDataScript.NodeType.DECK_MANAGEMENT,
		MapNodeDataScript.NodeType.SHOP,
		MapNodeDataScript.NodeType.REST
	]
	for _index in range(service_count - service_types.size()):
		service_types.append(
			[
				MapNodeDataScript.NodeType.DECK_MANAGEMENT,
				MapNodeDataScript.NodeType.SHOP,
				MapNodeDataScript.NodeType.REST
			][rng.randi_range(0, 2)]
		)
	_shuffle(service_types, rng)

	for index in range(service_count):
		_set_service_node_type(candidates[index], service_types[index])


func _assign_encounter_nodes(map_run: MapRunDataScript, rng: RandomNumberGenerator) -> void:
	var available_nodes: Array[MapNodeDataScript] = []
	for map_node in map_run.nodes:
		if map_node.floor_index >= 2 and map_node.floor_index < FLOORS_BEFORE_BOSS:
			if not _is_service_node(map_node.node_type):
				available_nodes.append(map_node)
				var roll := rng.randf()
				if roll < 0.6:
					map_node.node_type = MapNodeDataScript.NodeType.NORMAL_BATTLE
				elif roll < 0.8:
					map_node.node_type = MapNodeDataScript.NodeType.ELITE_BATTLE
				else:
					map_node.node_type = MapNodeDataScript.NodeType.EVENT

	_shuffle(available_nodes, rng)
	var has_elite := false
	var has_event := false
	for map_node in available_nodes:
		has_elite = has_elite or map_node.node_type == MapNodeDataScript.NodeType.ELITE_BATTLE
		has_event = has_event or map_node.node_type == MapNodeDataScript.NodeType.EVENT
	if not has_elite:
		available_nodes[0].node_type = MapNodeDataScript.NodeType.ELITE_BATTLE
	if not has_event:
		var event_candidate_index := 0
		if available_nodes[0].node_type == MapNodeDataScript.NodeType.ELITE_BATTLE:
			event_candidate_index = 1
		available_nodes[event_candidate_index].node_type = MapNodeDataScript.NodeType.EVENT


func _connect_floors(map_run: MapRunDataScript) -> void:
	for floor_index in range(FLOORS_BEFORE_BOSS):
		var current_nodes := map_run.get_nodes_on_floor(floor_index)
		var next_nodes := map_run.get_nodes_on_floor(floor_index + 1)
		for current_index in range(current_nodes.size()):
			var next_index := int(round(
				float(current_index) * float(next_nodes.size() - 1)
				/ float(max(current_nodes.size() - 1, 1))
			))
			_connect(current_nodes[current_index], next_nodes[next_index])
		for next_index in range(next_nodes.size()):
			var current_index := int(round(
				float(next_index) * float(current_nodes.size() - 1)
				/ float(max(next_nodes.size() - 1, 1))
			))
			_connect(current_nodes[current_index], next_nodes[next_index])


func _connect(from_node: MapNodeDataScript, to_node: MapNodeDataScript) -> void:
	if not from_node.connected_node_ids.has(to_node.node_id):
		from_node.connected_node_ids.append(to_node.node_id)


func _is_service_node(node_type: int) -> bool:
	return (
		node_type == MapNodeDataScript.NodeType.DECK_MANAGEMENT
		or node_type == MapNodeDataScript.NodeType.SHOP
		or node_type == MapNodeDataScript.NodeType.REST
	)


func _set_service_node_type(map_node: MapNodeDataScript, node_type: int) -> void:
	match node_type:
		MapNodeDataScript.NodeType.DECK_MANAGEMENT:
			map_node.node_type = MapNodeDataScript.NodeType.DECK_MANAGEMENT
		MapNodeDataScript.NodeType.SHOP:
			map_node.node_type = MapNodeDataScript.NodeType.SHOP
		MapNodeDataScript.NodeType.REST:
			map_node.node_type = MapNodeDataScript.NodeType.REST


func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for index in range(values.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var value: Variant = values[index]
		values[index] = values[swap_index]
		values[swap_index] = value
