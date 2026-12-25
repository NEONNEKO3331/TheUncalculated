extends HBoxContainer
class_name CardHand

signal card_dropped(card: GameCard)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is GameCard


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var card := data as GameCard
	if card == null:
		return

	var old_parent := card.get_parent()
	if old_parent != self:
		old_parent.remove_child(card)
		add_child(card)

	move_child(card, get_child_count() - 1)
	card.is_selected = false
	card._update_card_style()
	card_dropped.emit(card)
