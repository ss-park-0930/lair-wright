class_name SelectionPaletteButton
extends Button

signal selection_tool_selected(selected: bool)


func _ready() -> void:
	toggle_mode = true
	MapEditorPaletteStyle.apply(self)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(func() -> void: selection_tool_selected.emit(button_pressed))


func _draw() -> void:
	var center := size * 0.5
	var cursor_points := PackedVector2Array([
		center + Vector2(-12.0, -16.0),
		center + Vector2(-12.0, 13.0),
		center + Vector2(-4.0, 5.0),
		center + Vector2(2.0, 17.0),
		center + Vector2(8.0, 14.0),
		center + Vector2(2.0, 3.0),
		center + Vector2(13.0, 3.0),
	])
	draw_colored_polygon(cursor_points, Color("d9edf7"))
	var outline := cursor_points.duplicate()
	outline.append(cursor_points[0])
	draw_polyline(outline, Color("396b82"), 2.0, true)


func configure(display_name: String) -> void:
	tooltip_text = display_name
	accessibility_name = display_name
	queue_redraw()
