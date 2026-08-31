class_name MapObjectiveRoomIconRenderer
extends RefCounted


static func draw_icon(
	canvas: CanvasItem,
	center: Vector2,
	size: float,
	kind: DungeonMapGraphNodeKind.Value,
	alpha: float = 1.0
) -> void:
	if canvas == null or size <= 0.0:
		return
	match kind:
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			_draw_guard_shield(canvas, center, size, alpha)
		DungeonMapGraphNodeKind.Value.NEST:
			_draw_treasure(canvas, center, size, alpha)


static func _draw_guard_shield(
	canvas: CanvasItem,
	center: Vector2,
	size: float,
	alpha: float
) -> void:
	var points := PackedVector2Array([
		center + Vector2(0.0, -0.46) * size,
		center + Vector2(0.36, -0.28) * size,
		center + Vector2(0.3, 0.18) * size,
		center + Vector2(0.0, 0.48) * size,
		center + Vector2(-0.3, 0.18) * size,
		center + Vector2(-0.36, -0.28) * size,
	])
	canvas.draw_colored_polygon(points, Color(0.86, 0.25, 0.22, alpha))
	var outline := points.duplicate()
	outline.append(points[0])
	canvas.draw_polyline(outline, Color(1.0, 0.82, 0.6, alpha), maxf(2.0, size * 0.07), true)
	canvas.draw_line(
		center + Vector2(0.0, -0.25) * size,
		center + Vector2(0.0, 0.25) * size,
		Color(1.0, 0.9, 0.72, alpha),
		maxf(2.0, size * 0.08),
		true
	)
	canvas.draw_line(
		center + Vector2(-0.17, -0.03) * size,
		center + Vector2(0.17, -0.03) * size,
		Color(1.0, 0.9, 0.72, alpha),
		maxf(2.0, size * 0.08),
		true
	)


static func _draw_treasure(
	canvas: CanvasItem,
	center: Vector2,
	size: float,
	alpha: float
) -> void:
	var outline := Color(0.25, 0.13, 0.04, alpha)
	var gold := Color(1.0, 0.75, 0.18, alpha)
	for offset in [Vector2(-0.32, 0.25), Vector2(-0.12, 0.31), Vector2(0.1, 0.28), Vector2(0.3, 0.24)]:
		canvas.draw_circle(center + offset * size, size * 0.12, gold)
		canvas.draw_arc(center + offset * size, size * 0.12, 0.0, TAU, 12, outline, maxf(1.2, size * 0.035), true)
	var chest_rect := Rect2(center + Vector2(-0.38, -0.08) * size, Vector2(0.76, 0.38) * size)
	canvas.draw_rect(chest_rect, Color(0.55, 0.25, 0.07, alpha), true)
	canvas.draw_rect(chest_rect, outline, false, maxf(1.5, size * 0.045))
	var lid := PackedVector2Array([
		center + Vector2(-0.38, -0.08) * size,
		center + Vector2(-0.28, -0.32) * size,
		center + Vector2(0.28, -0.32) * size,
		center + Vector2(0.38, -0.08) * size,
	])
	canvas.draw_colored_polygon(lid, Color(0.68, 0.34, 0.09, alpha))
	var lid_outline := lid.duplicate()
	lid_outline.append(lid[0])
	canvas.draw_polyline(lid_outline, outline, maxf(1.5, size * 0.045), true)
	canvas.draw_line(center + Vector2(-0.38, 0.02) * size, center + Vector2(0.38, 0.02) * size, gold, maxf(2.0, size * 0.07), true)
	canvas.draw_rect(Rect2(center + Vector2(-0.08, -0.02) * size, Vector2(0.16, 0.18) * size), gold, true)


static func _draw_ellipse(
	canvas: CanvasItem,
	rect: Rect2,
	fill: Color,
	outline_color: Color,
	outline_width: float
) -> void:
	var points := PackedVector2Array()
	for index in range(17):
		var angle := TAU * float(index) / 16.0
		points.append(rect.get_center() + Vector2(
			cos(angle) * rect.size.x * 0.5,
			sin(angle) * rect.size.y * 0.5
		))
	canvas.draw_colored_polygon(points, fill)
	canvas.draw_polyline(points, outline_color, outline_width, true)
