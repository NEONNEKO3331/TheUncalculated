extends Resource
class_name BattleRewardData

@export_range(0, 1000, 1) var minimum_gold: int = 8
@export_range(0, 1000, 1) var maximum_gold: int = 12
@export_enum("Common", "Rare", "Special") var minimum_card_rarity: int = 0
@export_enum("Common", "Rare", "Special") var maximum_card_rarity: int = 1
@export_range(0, 3, 1) var guaranteed_special_cards: int = 0
@export_range(1, 3, 1) var card_choice_count: int = 3
