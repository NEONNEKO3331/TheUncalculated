extends SceneTree

const CARD_PREVIEW_SCENE = preload("res://scenes/cards/card_test.tscn")

var failure_count: int = 0


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var preview := CARD_PREVIEW_SCENE.instantiate() as Control
	root.add_child(preview)
	await process_frame
	await process_frame

	var hand_scroll := preview.get_node(
		"MainMargin/MainVBox/HandPanel/HandScroll"
	) as ScrollContainer
	var hand := preview.get_node(
		"MainMargin/MainVBox/HandPanel/HandScroll/Hand"
	) as CardHand
	_assert(hand.get_child_count() == 20, "The preview should display every card in the database.")
	_assert(
		hand_scroll.get_h_scroll_bar().max_value > hand_scroll.get_h_scroll_bar().page,
		"The preview hand should have a horizontal scroll range."
	)
	if failure_count == 0:
		print("Card preview scroll tests passed.")
	quit(failure_count)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
