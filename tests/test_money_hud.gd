extends SceneTree

var failure_count: int = 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var hud := root.get_node_or_null("MoneyHud")
	_assert(hud != null, "The money HUD should be available across scenes.")
	if hud == null:
		quit(failure_count)
		return

	var gold_label := hud.get_node_or_null("GoldPanel/GoldLabel") as Label
	_assert(gold_label != null, "The HUD should display a gold label.")
	if gold_label == null:
		quit(failure_count)
		return

	var game_state := root.get_node("GameState")
	game_state.gold = 25
	_assert(gold_label.text == "GOLD  25", "The HUD should show the current Gold amount.")
	game_state.spend_gold(7)
	_assert(gold_label.text == "GOLD  18", "The HUD should update after spending Gold.")
	game_state.add_gold(3)
	_assert(gold_label.text == "GOLD  21", "The HUD should update after receiving Gold.")
	game_state.start_new_run()
	_assert(gold_label.text == "GOLD  0", "The HUD should update when a new run resets Gold.")

	if failure_count == 0:
		print("Money HUD tests passed.")
	quit(failure_count)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
