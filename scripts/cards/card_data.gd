extends Resource
class_name CardData

enum CardType {
	NUMBER,
	OPERATOR,
	MODIFIER,
	SKILL
}

enum Rarity {
	COMMON,
	RARE,
	SPECIAL
}

enum SkillEffect {
	NONE,
	APPLY_BURN,
	APPLY_VULNERABLE,
	GAIN_SHIELD,
	FREEZE_ENEMY
}

@export_group("Card Information")
@export var card_id: String = ""
@export var card_name: String = ""
@export var card_type: CardType = CardType.NUMBER
@export var rarity: Rarity = Rarity.COMMON
@export var character_id: String = ""
@export_multiline var description: String = ""

@export_group("Card Value")
@export var number_value: int = 0
@export var operator_symbol: String = ""

@export_group("Card Cost")
@export var energy_cost: int = 0

@export_group("Card Effect")
@export var result_multiplier: int = 1
@export var skill_effect: SkillEffect = SkillEffect.NONE
@export var skill_value: int = 0
@export var skill_duration: int = 1


func is_skill_card() -> bool:
	return card_type == CardType.SKILL


func has_skill_effect(effect_name: String) -> bool:
	var effect_value: Variant = SkillEffect.get(effect_name)
	return effect_value != null and skill_effect == int(effect_value)
