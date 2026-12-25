extends SceneTree

const StatusEffectManagerScript = preload("res://scripts/combat/status_effect_manager.gd")

var failure_count: int = 0


func _initialize() -> void:
	_test_burn_and_poison_stacks()
	_test_weak_and_vulnerable()
	_test_freeze_is_consumed_once()
	_test_invalid_application_is_rejected()

	if failure_count == 0:
		print("Status effect manager tests passed.")
	quit(failure_count)


func _test_burn_and_poison_stacks() -> void:
	var manager := StatusEffectManagerScript.new() as StatusEffectManagerScript
	_assert(manager.apply_effect(StatusEffectManagerScript.Effect.BURN, 3), "Burn should apply.")
	_assert(manager.apply_effect(StatusEffectManagerScript.Effect.POISON, 2), "Poison should apply.")
	_assert(manager.apply_effect(StatusEffectManagerScript.Effect.BURN, 1), "Burn should stack.")
	_assert(manager.get_stacks(StatusEffectManagerScript.Effect.BURN) == 4, "Burn applications should add stacks.")

	_assert(manager.process_turn_start() == 2, "Poison should damage at the start of the target turn.")
	_assert(manager.get_stacks(StatusEffectManagerScript.Effect.POISON) == 1, "Poison should lose one stack after ticking.")
	_assert(manager.get_stacks(StatusEffectManagerScript.Effect.BURN) == 4, "Burn should not tick at turn start.")
	_assert(manager.process_turn_end() == 4, "Burn should damage at the end of the target turn.")
	_assert(manager.get_stacks(StatusEffectManagerScript.Effect.BURN) == 3, "Burn should lose one stack after ticking.")
	_assert(manager.process_turn_start() == 1, "The final Poison stack should deal one damage.")
	_assert(manager.process_turn_start() == 0, "Poison should be removed after its final tick.")


func _test_weak_and_vulnerable() -> void:
	var manager := StatusEffectManagerScript.new() as StatusEffectManagerScript
	_assert(manager.apply_effect(StatusEffectManagerScript.Effect.WEAK, 1, 2), "Weak should apply.")
	_assert(manager.apply_effect(StatusEffectManagerScript.Effect.VULNERABLE, 1, 2), "Vulnerable should apply.")
	_assert(manager.modify_outgoing_damage(20) == 15, "Weak should reduce outgoing damage by 25%.")
	_assert(manager.modify_incoming_damage(10) == 15, "Vulnerable should increase incoming damage by 50%.")

	manager.process_turn_end()
	_assert(manager.get_duration(StatusEffectManagerScript.Effect.WEAK) == 1, "Weak should lose one target turn.")
	_assert(manager.apply_effect(StatusEffectManagerScript.Effect.WEAK, 1, 2), "Reapplying Weak should refresh it.")
	_assert(manager.get_duration(StatusEffectManagerScript.Effect.WEAK) == 2, "Weak should refresh without stacking strength.")
	manager.process_turn_end()
	manager.process_turn_end()
	_assert(not manager.has_effect(StatusEffectManagerScript.Effect.WEAK), "Weak should expire after two target turns.")
	_assert(not manager.has_effect(StatusEffectManagerScript.Effect.VULNERABLE), "Vulnerable should expire after two target turns.")


func _test_freeze_is_consumed_once() -> void:
	var manager := StatusEffectManagerScript.new() as StatusEffectManagerScript
	_assert(manager.apply_effect(StatusEffectManagerScript.Effect.FREEZE), "Freeze should apply.")
	_assert(manager.has_effect(StatusEffectManagerScript.Effect.FREEZE), "Freeze should be visible before the action.")
	_assert(manager.consume_freeze(), "Freeze should skip and consume one action.")
	_assert(not manager.consume_freeze(), "A consumed Freeze should not skip another action.")


func _test_invalid_application_is_rejected() -> void:
	var manager := StatusEffectManagerScript.new() as StatusEffectManagerScript
	_assert(not manager.apply_effect(StatusEffectManagerScript.Effect.BURN, 0), "Zero stacks should be rejected.")
	_assert(not manager.apply_effect(StatusEffectManagerScript.Effect.WEAK, 1, 0), "Zero duration should be rejected.")
	_assert(manager.get_display_text() == "STATUS · NONE", "An empty status list should have a clear UI label.")


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
