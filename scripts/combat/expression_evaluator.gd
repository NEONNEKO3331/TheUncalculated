extends RefCounted
class_name ExpressionEvaluator

const MIN_NUMBER_CARDS: int = 2
const MAX_NUMBER_CARDS: int = 3
const MAX_ARITHMETIC_CARDS: int = 5
const MAX_EXPRESSION_CARDS: int = MAX_ARITHMETIC_CARDS + 1


static func evaluate(cards: Array[CardData]) -> Dictionary:
	var validation_error := _validate(cards)
	if not validation_error.is_empty():
		return _failure(validation_error)

	var arithmetic_card_count := cards.size()
	var result_multiplier := 1
	if cards.back().card_type == CardData.CardType.MODIFIER:
		arithmetic_card_count -= 1
		result_multiplier = cards.back().result_multiplier

	var values: Array[int] = []
	var operators: Array[String] = []
	for index in range(arithmetic_card_count):
		var card := cards[index]
		if index % 2 == 0:
			values.append(card.number_value)
		else:
			operators.append(card.operator_symbol)

	var operator_index := 0
	while operator_index < operators.size():
		var operator_symbol := operators[operator_index]
		if operator_symbol in ["×", "*", "÷", "/"]:
			var left_value := values[operator_index]
			var right_value := values[operator_index + 1]
			if operator_symbol in ["÷", "/"]:
				if right_value == 0:
					return _failure("Division by zero is not allowed.")
				if left_value % right_value != 0:
					return _failure("Division must produce an integer.")
				values[operator_index] = floori(float(left_value) / float(right_value))
			else:
				values[operator_index] = left_value * right_value
			values.remove_at(operator_index + 1)
			operators.remove_at(operator_index)
		else:
			operator_index += 1

	var result := values[0]
	for index in range(operators.size()):
		match operators[index]:
			"+":
				result += values[index + 1]
			"-":
				result -= values[index + 1]
	return {
		"valid": true,
		"value": result * result_multiplier,
		"error": ""
	}


static func can_form_expression(cards: Array[CardData]) -> bool:
	for first_index in range(cards.size()):
		var first_card := cards[first_index]
		if first_card == null or first_card.card_type != CardData.CardType.NUMBER:
			continue
		for operator_index in range(cards.size()):
			var operator_card := cards[operator_index]
			if operator_card == null or operator_card.card_type != CardData.CardType.OPERATOR:
				continue
			for second_index in range(cards.size()):
				var second_card := cards[second_index]
				if (
					second_card == null
					or second_index == first_index
					or second_card.card_type != CardData.CardType.NUMBER
				):
					continue
				var candidate: Array[CardData] = [first_card, operator_card, second_card]
				if evaluate(candidate)["valid"]:
					return true
	return false


static func _validate(cards: Array[CardData]) -> String:
	if cards.is_empty():
		return "An expression needs at least two numbers and one operator."
	if cards.size() > MAX_EXPRESSION_CARDS:
		return "An expression cannot contain more than six cards."

	for card in cards:
		if card == null:
			return "The expression contains an invalid card."

	var arithmetic_card_count := cards.size()
	if cards.back().card_type == CardData.CardType.MODIFIER:
		if cards.back().result_multiplier <= 0:
			return "An expression modifier must have a positive multiplier."
		arithmetic_card_count -= 1

	if arithmetic_card_count < 3:
		return "An expression needs at least two numbers and one operator."
	if arithmetic_card_count > MAX_ARITHMETIC_CARDS:
		return "An expression cannot contain more than five arithmetic cards."
	if arithmetic_card_count % 2 == 0:
		return "Use alternating number and operator cards, starting and ending with a number."

	var number_count := 0
	var operator_count := 0
	for index in range(arithmetic_card_count):
		var card := cards[index]
		if index % 2 == 0:
			if card.card_type != CardData.CardType.NUMBER:
				return "Expected a number card at position %d." % (index + 1)
			number_count += 1
		else:
			if card.card_type != CardData.CardType.OPERATOR:
				return "Expected an operator card at position %d." % (index + 1)
			if card.operator_symbol not in ["+", "-", "×", "*", "÷", "/"]:
				return "Unsupported operator: %s." % card.operator_symbol
			operator_count += 1

	if number_count < MIN_NUMBER_CARDS or number_count > MAX_NUMBER_CARDS:
		return "An expression must use two or three number cards."
	if operator_count < 1 or operator_count > 2:
		return "An expression must use one or two operator cards."
	return ""


static func _failure(error_message: String) -> Dictionary:
	return {
		"valid": false,
		"value": 0,
		"error": error_message
	}
