extends SceneTree

const CombatResolverScript = preload("res://scripts/combat/combat_resolver.gd")

var failure_count: int = 0


func _initialize() -> void:
	_test_energy_cost()
	_test_insufficient_energy_does_not_advance_combos()
	_test_damage_cap_and_overflow_shield()
	_test_negative_result_shield()
	_test_double_strike()
	_test_perfect_calculation()
	_test_operator_master_requires_disjoint_sets()
	_test_triple_combo()
	_test_combo_chain_reset()
	_test_incoming_damage_and_shield()

	if failure_count == 0:
		print("Combat resolver tests passed.")
	quit(failure_count)


func _test_energy_cost() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	var outcome := resolver.resolve_expression(12, ["+"], 2)
	_assert(outcome["success"], "A valid expression should resolve.")
	_assert(outcome["energy_remaining"] == 1, "An expression should cost one Energy.")


func _test_insufficient_energy_does_not_advance_combos() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	var outcome := resolver.resolve_expression(12, ["+"], 0)
	_assert(not outcome["success"], "An expression should fail without Energy.")
	_assert(resolver.consecutive_expression_count == 0, "A failed expression must not advance combos.")
	_assert(not resolver.has_previous_result, "A failed expression must not become combo history.")


func _test_damage_cap_and_overflow_shield() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	var outcome := resolver.resolve_expression(40, ["+"], 3)
	_assert(outcome["damage"] == 30, "Damage should be capped at 30 before combo multipliers.")
	_assert(outcome["shield_gained"] == 2, "Ten overflow damage should grant two Shield.")


func _test_negative_result_shield() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	var outcome := resolver.resolve_expression(-4, ["-"], 3)
	_assert(outcome["damage"] == 0, "A negative result should not deal damage.")
	_assert(outcome["shield_gained"] == 4, "A negative result should grant Shield equal to its absolute value.")


func _test_double_strike() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	resolver.resolve_expression(10, ["+"], 3)
	var outcome := resolver.resolve_expression(12, ["+"], 2)
	_assert(outcome["damage"] == 14, "Double Strike damage should be rounded down.")
	_assert(outcome["damage_multiplier"] == 1.2, "Double Strike should use a 1.2 multiplier.")
	_assert(outcome["combo_effects"].has("Double Strike"), "Double Strike should be reported.")


func _test_perfect_calculation() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	resolver.resolve_expression(9, ["+"], 3)
	var outcome := resolver.resolve_expression(9, ["+"], 2)
	_assert(outcome["damage"] == 13, "Perfect Calculation damage should be rounded down.")
	_assert(outcome["damage_multiplier"] == 1.5, "Perfect Calculation should use a 1.5 multiplier.")
	_assert(not outcome["combo_effects"].has("Double Strike"), "Combo multipliers must not stack.")


func _test_operator_master_requires_disjoint_sets() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	resolver.resolve_expression(4, ["+", "-"], 3)
	var disjoint_outcome := resolver.resolve_expression(5, ["×"], 2)
	_assert(disjoint_outcome["shield_gained"] == 3, "Disjoint operator sets should grant three Shield.")
	_assert(disjoint_outcome["combo_effects"].has("Operator Master"), "Operator Master should be reported.")

	resolver.resolve_expression(6, ["+", "-"], 1)
	var overlapping_outcome := resolver.resolve_expression(7, ["-", "×"], 1)
	_assert(
		not overlapping_outcome["combo_effects"].has("Operator Master"),
		"Operator sets with any shared symbol should not trigger Operator Master."
	)


func _test_triple_combo() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	resolver.resolve_expression(1, ["+"], 3)
	resolver.resolve_expression(2, ["+"], 2)
	var outcome := resolver.resolve_expression(3, ["+"], 1)
	_assert(outcome["shield_gained"] == 5, "Triple Combo should grant five Shield.")
	_assert(outcome["combo_effects"].has("Triple Combo"), "Triple Combo should be reported.")
	_assert(resolver.consecutive_expression_count == 0, "The combo chain should reset after Triple Combo.")


func _test_combo_chain_reset() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	resolver.resolve_expression(8, ["+"], 3)
	resolver.reset_combo_chain()
	var outcome := resolver.resolve_expression(8, ["+"], 3)
	_assert(not outcome["combo_effects"].has("Perfect Calculation"), "A new turn should clear combo history.")
	_assert(resolver.consecutive_expression_count == 1, "A new turn should restart the combo count.")


func _test_incoming_damage_and_shield() -> void:
	var resolver := CombatResolverScript.new() as CombatResolverScript
	var partial_block: Dictionary = resolver.resolve_incoming_damage(7, 3)
	_assert(partial_block["hp_damage"] == 4, "Shield should absorb incoming damage before HP.")
	_assert(partial_block["shield_absorbed"] == 3, "The incoming attack should consume available Shield.")
	_assert(partial_block["shield_remaining"] == 0, "Spent Shield should not remain.")

	var full_block: Dictionary = resolver.resolve_incoming_damage(5, 8)
	_assert(full_block["hp_damage"] == 0, "Sufficient Shield should fully block the attack.")
	_assert(full_block["shield_remaining"] == 3, "Unspent Shield should remain until the next player turn.")


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
