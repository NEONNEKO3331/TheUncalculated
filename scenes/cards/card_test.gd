extends Control

const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const CARD_RESOURCES: Array[CardData] = [
	preload("res://resources/cards/number_1.tres"),
	preload("res://resources/cards/number_2.tres"),
	preload("res://resources/cards/number_3.tres"),
	preload("res://resources/cards/number_4.tres"),
	preload("res://resources/cards/number_5.tres"),
	preload("res://resources/cards/operator_add.tres"),
	preload("res://resources/cards/operator_subtract.tres"),
	preload("res://resources/cards/operator_multiply.tres")
]

@onready var hand: CardHand = $MainMargin/MainVBox/HandPanel/Hand


func _ready() -> void:
	for data in CARD_RESOURCES:
		var card := CARD_SCENE.instantiate() as GameCard
		hand.add_child(card)
		card.set_card_data(data)
		card.card_clicked.connect(_on_card_clicked)


func _on_card_clicked(card: GameCard) -> void:
	print("Selected card: ", card.card_data.card_name if card.card_data else "Unknown")
