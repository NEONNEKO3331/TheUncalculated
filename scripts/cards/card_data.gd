extends Resource
class_name CardData

enum CardType {
	NUMBER,
	OPERATOR
}

enum Rarity {
	COMMON,
	RARE,
	SPECIAL
}

@export_group("Card Information")
@export var card_id: String = ""
@export var card_name: String = ""
@export var card_type: CardType = CardType.NUMBER
@export var rarity: Rarity = Rarity.COMMON
@export_multiline var description: String = ""

@export_group("Card Value")
@export var number_value: int = 0
@export var operator_symbol: String = ""

@export_group("Card Cost")
@export var energy_cost: int = 0
