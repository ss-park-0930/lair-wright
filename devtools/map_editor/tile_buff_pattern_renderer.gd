class_name TileBuffPatternRenderer
extends RefCounted


static func draw_pattern(
	target: CanvasItem,
	rect: Rect2,
	definition: TileBuffVisualDefinition,
	alpha: float = 1.0
) -> void:
	if target == null or definition == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var color := definition.color
	color.a *= alpha
	var endpoints := _get_line_endpoints(rect, definition.direction)
	_draw_line_pattern(
		target,
		endpoints[0],
		endpoints[1],
		color,
		definition.line_pattern
	)
	_draw_border(target, rect, color, definition.border_pattern)


static func _get_line_endpoints(
	rect: Rect2,
	direction: TileBuffVisualDefinition.Direction
) -> Array[Vector2]:
	var inset := minf(rect.size.x, rect.size.y) * 0.14
	var inner := rect.grow(-inset)
	match direction:
		TileBuffVisualDefinition.Direction.VERTICAL:
			return [
				Vector2(inner.get_center().x, inner.position.y),
				Vector2(inner.get_center().x, inner.end.y),
			]
		TileBuffVisualDefinition.Direction.DIAGONAL_DOWN:
			return [inner.position, inner.end]
		TileBuffVisualDefinition.Direction.DIAGONAL_UP:
			return [
				Vector2(inner.position.x, inner.end.y),
				Vector2(inner.end.x, inner.position.y),
			]
		_:
			return [
				Vector2(inner.position.x, inner.get_center().y),
				Vector2(inner.end.x, inner.get_center().y),
			]


static func _draw_line_pattern(
	target: CanvasItem,
	from: Vector2,
	to: Vector2,
	color: Color,
	line_pattern: TileBuffVisualDefinition.LinePattern
) -> void:
	var width := 3.0
	match line_pattern:
		TileBuffVisualDefinition.LinePattern.DASHED:
			target.draw_dashed_line(from, to, color, width, 6.0, true)
		TileBuffVisualDefinition.LinePattern.DOUBLE:
			var normal := (to - from).normalized().orthogonal() * 2.5
			target.draw_line(from + normal, to + normal, color, width, true)
			target.draw_line(from - normal, to - normal, color, width, true)
		_:
			target.draw_line(from, to, color, width, true)


static func _draw_border(
	target: CanvasItem,
	rect: Rect2,
	color: Color,
	border_pattern: TileBuffVisualDefinition.BorderPattern
) -> void:
	if border_pattern == TileBuffVisualDefinition.BorderPattern.SOLID:
		target.draw_rect(rect, color, false, 2.0)
		return
	var top_left := rect.position
	var top_right := Vector2(rect.end.x, rect.position.y)
	var bottom_right := rect.end
	var bottom_left := Vector2(rect.position.x, rect.end.y)
	for segment in [
		[top_left, top_right],
		[top_right, bottom_right],
		[bottom_right, bottom_left],
		[bottom_left, top_left],
	]:
		target.draw_dashed_line(segment[0], segment[1], color, 2.0, 5.0, true)
