extends Resource
class_name MapNodeData

enum NodeType {
	NORMAL_BATTLE,
	ELITE_BATTLE,
	BOSS,
	EVENT,
	SHOP,
	REST,
	DECK_MANAGEMENT
}

@export var node_id: String = ""
@export var floor_index: int = 0
@export var column_index: int = 0
@export var node_type: NodeType = NodeType.NORMAL_BATTLE
@export var connected_node_ids: Array[String] = []
@export var is_visited: bool = false
@export var is_completed: bool = false
@export var shop_offer_card_ids: Array[String] = []
@export var purchased_card_ids: Array[String] = []
@export var shop_purchase_count: int = 0
@export var healing_purchase_count: int = 0
