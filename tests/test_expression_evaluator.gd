extends SceneTree

const ExpressionEvaluatorScript = preload("res://scripts/combat/expression_evaluator.gd")
const CardDataScript = preload("res://scripts/cards/card_data.gd")

var failure_count: int = 0


func _initialize() -> void:
	_test_precedence()
	_test_left_to_right()
	_test_negative_result()
	_test_integer_division()
	_test_non_integer_division()
	_test_division_by_zero()
	_test_incomplete_expression()
	_test_invalid_card_order()
	_test_unsupported_operator()
	_test_expression_size_limit()
	_test_result_modifier()
	_test_hand_can_form_expression()

	if failure_count == 0:
		print("Expression evaluator tests passed.")
	quit(failure_count)


func _test_precedence() -> void:
	_assert_result(
		[_number(3), _operator("+"), _number(4), _operator("×"), _number(2)],
		11,
		"multiplication precedence"
	)
	_assert_result(
		[_number(3), _operator("+"), _number(8), _operator("/"), _number(2)],
		7,
		"division precedence"
	)
	_assert_result(
		[_number(8), _operator("/"), _number(2), _operator("×"), _number(2)],
		8,
		"multiplication and division left-to-right"
	)


func _test_left_to_right() -> void:
	_assert_result(
		[_number(8), _operator("-"), _number(3), _operator("-"), _number(2)],
		3,
		"left-to-right subtraction"
	)


func _test_negative_result() -> void:
	_assert_result(
		[_number(2), _operator("-"), _number(5)],
		-3,
		"negative result"
	)


func _test_integer_division() -> void:
	_assert_result(
		[_number(8), _operator("/"), _number(2)],
		4,
		"integer division"
	)


func _test_non_integer_division() -> void:
	_assert_invalid(
		[_number(5), _operator("/"), _number(2)],
		"Division must produce an integer."
	)


func _test_division_by_zero() -> void:
	_assert_invalid(
		[_number(5), _operator("/"), _number(0)],
		"Division by zero is not allowed."
	)


func _test_incomplete_expression() -> void:
	_assert_invalid([_number(3)], "An expression needs at least two numbers and one operator.")


func _test_invalid_card_order() -> void:
	_assert_invalid(
		[_number(3), _operator("+"), _operator("-"), _number(2)],
		"Use alternating number and operator cards, starting and ending with a number."
	)


func _test_unsupported_operator() -> void:
	_assert_invalid(
		[_number(3), _operator("^"), _number(2)],
		"Unsupported operator: ^."
	)


func _test_expression_size_limit() -> void:
	_assert_invalid(
		[
			_number(1),
			_operator("+"),
			_number(2),
			_operator("+"),
			_number(3),
			_operator("+"),
			_number(4)
		],
		"An expression cannot contain more than six cards."
	)


func _test_result_modifier() -> void:
	var double_result := CardDataScript.new() as CardDataScript
	double_result.card_type = CardDataScript.CardType.MODIFIER
	double_result.result_multiplier = 2
	_assert_result(
		[_number(3), _operator("+"), _number(4), double_result],
		14,
		"a final modifier doubles the evaluated result"
	)
	_assert_invalid(
		[_number(3), double_result, _operator("+"), _number(4)],
		"Use alternating number and operator cards, starting and ending with a number."
	)

	var invalid_multiplier := CardDataScript.new() as CardDataScript
	invalid_multiplier.card_type = CardDataScript.CardType.MODIFIER
	invalid_multiplier.result_multiplier = 0
	_assert_invalid(
		[_number(3), _operator("+"), _number(4), invalid_multiplier],
		"An expression modifier must have a positive multiplier."
	)


func _test_hand_can_form_expression() -> void:
	_assert_can_form(
		[_number(2), _number(3), _operator("+")],
		true,
		"A hand with two numbers and an operator should be playable."
	)
	_assert_can_form(
		[_number(2), _number(2), _operator("+")],
		true,
		"Two copies of the same card resource should count as separate cards."
	)
	_assert_can_form(
		[_number(2), _number(3), _number(4)],
		false,
		"A hand containing only numbers should not be playable."
	)
	_assert_can_form(
		[_number(2), _number(3), _operator("/")],
		false,
		"A hand with no valid integer division should not count as playable."
	)


func _assert_result(cards: Array[CardDataScript], expected: int, test_name: String) -> void:
	var result: Dictionary = ExpressionEvaluatorScript.evaluate(cards)
	if not result["valid"] or result["value"] != expected:
		_fail("%s: expected %d, got %s" % [test_name, expected, str(result)])


func _assert_invalid(cards: Array[CardDataScript], expected_error: String) -> void:
	var result: Dictionary = ExpressionEvaluatorScript.evaluate(cards)
	if result["valid"] or result["error"] != expected_error:
		_fail("Expected error '%s', got %s" % [expected_error, str(result)])


func _assert_can_form(cards: Array[CardDataScript], expected: bool, test_name: String) -> void:
	if ExpressionEvaluatorScript.can_form_expression(cards) != expected:
		_fail(test_name)


func _number(value: int) -> CardDataScript:
	var card := CardDataScript.new() as CardDataScript
	card.card_type = CardDataScript.CardType.NUMBER
	card.number_value = value
	return card


func _operator(symbol: String) -> CardDataScript:
	var card := CardDataScript.new() as CardDataScript
	card.card_type = CardDataScript.CardType.OPERATOR
	card.operator_symbol = symbol
	return card


func _fail(message: String) -> void:
	failure_count += 1
	push_error(message)
