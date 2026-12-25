extends RefCounted
class_name CombatResolver

const EXPRESSION_ENERGY_COST: int = 1
const DAMAGE_CAP: int = 30
const OVERFLOW_PER_SHIELD: int = 5
const TRIPLE_COMBO_LENGTH: int = 3
const TRIPLE_COMBO_SHIELD: int = 5
const OPERATOR_MASTER_SHIELD: int = 3
const DOUBLE_STRIKE_MULTIPLIER: float = 1.2
const PERFECT_CALCULATION_MULTIPLIER: float = 1.5

var has_previous_result: bool = false
var previous_result: int = 0
var previous_operators: Array[String] = []
var consecutive_expression_count: int = 0


func reset_combo_chain() -> void:
	has_previous_result = false
	previous_result = 0
	previous_operators.clear()
	consecutive_expression_count = 0


func resolve_incoming_damage(amount: int, current_shield: int) -> Dictionary:
	var attack_damage := maxi(amount, 0)
	var available_shield := maxi(current_shield, 0)
	var shield_absorbed := mini(attack_damage, available_shield)
	return {
		"hp_damage": attack_damage - shield_absorbed,
		"shield_absorbed": shield_absorbed,
		"shield_remaining": available_shield - shield_absorbed
	}


func resolve_expression(
	expression_result: int,
	operators: Array[String],
	current_energy: int
) -> Dictionary:
	if current_energy < EXPRESSION_ENERGY_COST:
		return _failure("Not enough Energy to play an expression.")
	if operators.is_empty():
		return _failure("An expression must contain at least one operator.")

	var effects: Array[String] = []
	var shield_gained := 0
	var damage_multiplier: float = 1.0

	if has_previous_result and expression_result > 0 and previous_result > 0:
		if expression_result == previous_result:
			damage_multiplier = PERFECT_CALCULATION_MULTIPLIER
			effects.append("Perfect Calculation")
		else:
			damage_multiplier = DOUBLE_STRIKE_MULTIPLIER
			effects.append("Double Strike")

	var base_damage := mini(maxi(expression_result, 0), DAMAGE_CAP)
	var damage := floori(float(base_damage) * damage_multiplier)
	var overflow := maxi(expression_result - DAMAGE_CAP, 0)
	shield_gained += floori(float(overflow) / float(OVERFLOW_PER_SHIELD))

	if expression_result < 0:
		shield_gained += absi(expression_result)

	var current_operator_set := _unique_operators(operators)
	if has_previous_result and _operator_sets_do_not_overlap(
		current_operator_set,
		previous_operators
	):
		shield_gained += OPERATOR_MASTER_SHIELD
		effects.append("Operator Master")

	consecutive_expression_count += 1
	if consecutive_expression_count >= TRIPLE_COMBO_LENGTH:
		shield_gained += TRIPLE_COMBO_SHIELD
		effects.append("Triple Combo")
		consecutive_expression_count = 0

	has_previous_result = true
	previous_result = expression_result
	previous_operators = current_operator_set

	return {
		"success": true,
		"damage": damage,
		"shield_gained": shield_gained,
		"energy_remaining": current_energy - EXPRESSION_ENERGY_COST,
		"damage_multiplier": damage_multiplier,
		"combo_effects": effects,
		"combo_count": consecutive_expression_count
	}


func _unique_operators(operators: Array[String]) -> Array[String]:
	var unique: Array[String] = []
	for operator_symbol in operators:
		if not unique.has(operator_symbol):
			unique.append(operator_symbol)
	return unique


func _operator_sets_do_not_overlap(
	current_operators: Array[String],
	last_operators: Array[String]
) -> bool:
	if current_operators.is_empty() or last_operators.is_empty():
		return false
	for operator_symbol in current_operators:
		if last_operators.has(operator_symbol):
			return false
	return true


func _failure(error_message: String) -> Dictionary:
	return {
		"success": false,
		"error": error_message
	}
