extends RefCounted
class_name StatusEffectManager

enum Effect {
	BURN,
	POISON,
	WEAK,
	VULNERABLE,
	FREEZE
}

const WEAK_DAMAGE_MULTIPLIER: float = 0.75
const VULNERABLE_DAMAGE_MULTIPLIER: float = 1.5

var active_effects: Dictionary = {}


func apply_effect(effect: Effect, stacks: int = 1, duration: int = 1) -> bool:
	if stacks <= 0 or duration <= 0:
		return false

	match effect:
		Effect.BURN, Effect.POISON:
			var current_stacks := get_stacks(effect)
			active_effects[effect] = {"stacks": current_stacks + stacks}
		Effect.WEAK, Effect.VULNERABLE:
			active_effects[effect] = {"duration": duration}
		Effect.FREEZE:
			active_effects[effect] = {"duration": 1}
		_:
			return false
	return true


func process_turn_start() -> int:
	return _tick_stacks(Effect.POISON)


func process_turn_end() -> int:
	var burn_damage := _tick_stacks(Effect.BURN)
	for effect in [Effect.WEAK, Effect.VULNERABLE]:
		if not has_effect(effect):
			continue
		var remaining_duration := get_duration(effect) - 1
		if remaining_duration <= 0:
			active_effects.erase(effect)
		else:
			active_effects[effect] = {"duration": remaining_duration}
	return burn_damage


func consume_freeze() -> bool:
	if not has_effect(Effect.FREEZE):
		return false
	active_effects.erase(Effect.FREEZE)
	return true


func modify_outgoing_damage(amount: int) -> int:
	var damage := maxi(amount, 0)
	if has_effect(Effect.WEAK):
		damage = floori(float(damage) * WEAK_DAMAGE_MULTIPLIER)
	return damage


func modify_incoming_damage(amount: int) -> int:
	var damage := maxi(amount, 0)
	if has_effect(Effect.VULNERABLE):
		damage = floori(float(damage) * VULNERABLE_DAMAGE_MULTIPLIER)
	return damage


func has_effect(effect: Effect) -> bool:
	return active_effects.has(effect)


func get_stacks(effect: Effect) -> int:
	var status: Dictionary = active_effects.get(effect, {})
	return int(status.get("stacks", 0))


func get_duration(effect: Effect) -> int:
	var status: Dictionary = active_effects.get(effect, {})
	return int(status.get("duration", 0))


func get_display_text() -> String:
	var entries := PackedStringArray()
	if has_effect(Effect.BURN):
		entries.append("BURN %d" % get_stacks(Effect.BURN))
	if has_effect(Effect.POISON):
		entries.append("POISON %d" % get_stacks(Effect.POISON))
	if has_effect(Effect.WEAK):
		entries.append("WEAK %dT" % get_duration(Effect.WEAK))
	if has_effect(Effect.VULNERABLE):
		entries.append("VULNERABLE %dT" % get_duration(Effect.VULNERABLE))
	if has_effect(Effect.FREEZE):
		entries.append("FROZEN")
	if entries.is_empty():
		return "STATUS · NONE"
	return "STATUS · " + " · ".join(entries)


func _tick_stacks(effect: Effect) -> int:
	if not has_effect(effect):
		return 0
	var current_stacks := get_stacks(effect)
	if current_stacks <= 1:
		active_effects.erase(effect)
	else:
		active_effects[effect] = {"stacks": current_stacks - 1}
	return current_stacks
