extends Control
class_name BattleBackground


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0D1024"))

	for index in range(110):
		var x := fposmod(float(index * 79 + 23), maxf(size.x, 1.0))
		var y := fposmod(float(index * 131 + 47), maxf(size.y, 1.0))
		var star_size := 1.0 if index % 5 != 0 else 2.0
		var alpha := 0.24 + float(index % 4) * 0.12
		draw_rect(
			Rect2(Vector2(x, y), Vector2(star_size, star_size)),
			Color(0.65, 0.75, 1.0, alpha)
		)

	draw_arc(
		Vector2(size.x * 0.78, size.y * 0.42),
		minf(size.x, size.y) * 0.24,
		0.0,
		TAU,
		96,
		Color(0.35, 0.25, 0.62, 0.18),
		2.0
	)
