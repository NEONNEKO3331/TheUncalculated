extends HBoxContainer
class_name CardHand

signal card_dropped(card: GameCard)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is GameCard and data.get_parent() == self


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var card := data as GameCard
	if card != null:
		reorder_card_at_position(card, get_global_transform() * at_position)


func reorder_card_at_position(card: GameCard, drop_global_position: Vector2) -> void:
	if card.get_parent() != self:
		return

	var insertion_index := 0
	for sibling in get_children():
		if sibling == card:
			continue
		var sibling_card := sibling as Control
		var midpoint_x := sibling_card.global_position.x + sibling_card.size.x / 2.0
		if drop_global_position.x < midpoint_x:
			break
		insertion_index += 1

	move_child(card, insertion_index)
	card_dropped.emit(card)
