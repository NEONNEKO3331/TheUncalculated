extends PanelContainer
class_name GameCard

signal card_clicked(card: GameCard)

@export var card_data: CardData

@onready var card_name_label: Label = $MarginContainer/VBoxContainer/CardName
@onready var card_value_label: Label = $MarginContainer/VBoxContainer/CardValue
@onready var card_description_label: Label = $MarginContainer/VBoxContainer/CardDescription

var is_selected: bool = false
var is_hovered: bool = false


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_update_card_display()
	_update_card_style()


func set_card_data(data: CardData) -> void:
	card_data = data
	if is_node_ready():
		_update_card_display()
		_update_card_style()


func set_selected(selected: bool) -> void:
	is_selected = selected
	_update_card_style()


func _update_card_display() -> void:
	if card_data == null:
		card_name_label.text = "Unknown Card"
		card_value_label.text = "?"
		card_description_label.text = ""
		return

	card_name_label.text = "%s +" % card_data.card_name if card_data.is_upgraded else card_data.card_name
	card_description_label.text = card_data.get_display_description()

	if card_data.card_type == CardData.CardType.NUMBER:
		card_value_label.text = str(card_data.number_value)
	elif card_data.card_type == CardData.CardType.OPERATOR:
		card_value_label.text = card_data.operator_symbol
	elif card_data.card_type == CardData.CardType.MODIFIER:
		card_value_label.text = "×%d" % card_data.result_multiplier
	else:
		card_value_label.text = "SKILL"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			is_selected = not is_selected
			card_clicked.emit(self)
			_update_card_style()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if card_data == null or not get_parent() is CardHand:
		return null

	var preview := duplicate() as Control
	preview.modulate = Color(1, 1, 1, 0.8)
	set_drag_preview(preview)
	return self


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is GameCard and data != self and data.get_parent() == get_parent()


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var hand := get_parent() as CardHand
	var card := data as GameCard
	if hand != null and card != null:
		hand.reorder_card_at_position(card, get_global_transform() * at_position)


func _on_mouse_entered() -> void:
	is_hovered = true
	_update_card_style()


func _on_mouse_exited() -> void:
	is_hovered = false
	_update_card_style()


func _update_card_style() -> void:
	var style := StyleBoxFlat.new()

	if is_selected:
		style.bg_color = Color("#55447D")
		style.border_color = Color("#F3D77B")
	elif card_data != null and card_data.card_type == CardData.CardType.OPERATOR:
		style.bg_color = Color("#203C4B")
		style.border_color = Color("#83E4D1")
	elif card_data != null and card_data.card_type == CardData.CardType.MODIFIER:
		style.bg_color = Color("#453B22")
		style.border_color = Color("#F3D77B")
	elif card_data != null and card_data.is_skill_card():
		style.bg_color = Color("#302647")
		style.border_color = Color("#C29AFF")
	else:
		style.bg_color = Color("#292044")
		style.border_color = Color("#7965A5")

	if is_hovered:
		style.border_color = Color("#FFF0A8") if is_selected else Color("#B9A2FF")

	style.set_border_width_all(4 if is_selected or is_hovered else 2)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 12 if is_hovered else 5
	style.shadow_offset = Vector2(0, 7 if is_hovered else 3)
	add_theme_stylebox_override("panel", style)

	scale = Vector2(1.06, 1.06) if is_hovered else Vector2.ONE
	z_index = 10 if is_hovered else 0
