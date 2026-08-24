class_name TileBuffVisualPreview
extends Control

var _definition: TileBuffVisualDefinition


func configure(definition: TileBuffVisualDefinition) -> void:
	_definition = definition
	custom_minimum_size = Vector2(48.0, 48.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	if _definition == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.09, 0.08, 0.94), true)
	TileBuffPatternRenderer.draw_pattern(
		self,
		Rect2(Vector2.ONE * 3.0, size - Vector2.ONE * 6.0),
		_definition,
		0.4
	)
	var icon_size := minf(size.x, size.y) * 0.62
	TileBuffIconRenderer.draw_icon(
		self,
		Rect2(size * 0.5 - Vector2.ONE * icon_size * 0.5, Vector2.ONE * icon_size),
		_definition.buff_id,
		_definition.buff_type
	)
