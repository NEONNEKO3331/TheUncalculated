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
	SPECIAL,
	EPIC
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
@export var is_upgraded: bool = false


func is_skill_card() -> bool:
	return card_type == CardType.SKILL


func has_skill_effect(effect_name: String) -> bool:
	var effect_value: Variant = SkillEffect.get(effect_name)
	return effect_value != null and skill_effect == int(effect_value)


func can_be_upgraded() -> bool:
	if is_upgraded:
		return false
	match card_type:
		CardType.NUMBER, CardType.MODIFIER:
			return true
		CardType.SKILL:
			if has_skill_effect("APPLY_BURN") or has_skill_effect("GAIN_SHIELD"):
				return skill_value > 0
			if has_skill_effect("APPLY_VULNERABLE"):
				return skill_duration > 0
			if has_skill_effect("FREEZE_ENEMY"):
				return energy_cost > 0
	return false


func create_upgraded_copy() -> CardData:
	if not can_be_upgraded():
		return null

	var upgraded_card := duplicate(true) as CardData
	match upgraded_card.card_type:
		CardType.NUMBER:
			upgraded_card.number_value += 1
		CardType.MODIFIER:
			upgraded_card.result_multiplier += 1
		CardType.SKILL:
			if upgraded_card.has_skill_effect("APPLY_BURN"):
				upgraded_card.skill_value += 1
			elif upgraded_card.has_skill_effect("APPLY_VULNERABLE"):
				upgraded_card.skill_duration += 1
			elif upgraded_card.has_skill_effect("GAIN_SHIELD"):
				upgraded_card.skill_value += 1
			elif upgraded_card.has_skill_effect("FREEZE_ENEMY"):
				upgraded_card.energy_cost -= 1
	upgraded_card.is_upgraded = true
	return upgraded_card


func get_display_description() -> String:
	if not is_upgraded:
		return description
	if card_type == CardType.MODIFIER:
		return "Multiply the final result by %d." % result_multiplier
	if has_skill_effect("APPLY_BURN"):
		return "Apply %d Burn to the enemy. Costs %d Energy." % [skill_value, energy_cost]
	if has_skill_effect("APPLY_VULNERABLE"):
		return "Apply Vulnerable for %d turns. Costs %d Energy." % [skill_duration, energy_cost]
	if has_skill_effect("GAIN_SHIELD"):
		return "Gain %d Shield. Costs %d Energy." % [skill_value, energy_cost]
	if has_skill_effect("FREEZE_ENEMY"):
		return "Freeze the enemy's next action. Costs %d Energy." % energy_cost
	return description
