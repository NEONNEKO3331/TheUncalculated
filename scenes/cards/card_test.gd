extends Control

const CARD_SCENE: PackedScene = preload("res://scenes/cards/card.tscn")
const CARD_DATABASE = preload("res://resources/cards/card_database.tres")

@onready var hand: CardHand = $MainMargin/MainVBox/HandPanel/HandScroll/Hand


func _ready() -> void:
	for data in CARD_DATABASE.cards:
		var card := CARD_SCENE.instantiate() as GameCard
		hand.add_child(card)
		card.set_card_data(data)
		card.card_clicked.connect(_on_card_clicked)


func _on_card_clicked(card: GameCard) -> void:
	print("Selected card: ", card.card_data.card_name if card.card_data else "Unknown")
