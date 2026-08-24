class_name NodeEraserPaletteButton
extends Button

signal eraser_selected(selected: bool)


func _ready() -> void:
	toggle_mode = true
	MapEditorPaletteStyle.apply(self)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(func() -> void: eraser_selected.emit(button_pressed))


func _draw() -> void:
	var center := size * 0.5
	var points := PackedVector2Array([
		Vector2(-15.0, -7.0),
		Vector2(8.0, -7.0),
		Vector2(15.0, 7.0),
		Vector2(-8.0, 7.0),
	])
	for index in range(points.size()):
		points[index] = center + points[index].rotated(-PI * 0.25)
	draw_colored_polygon(points, Color("ef8f9a"))
	draw_polyline(points + PackedVector2Array([points[0]]), Color("fff2df"), 2.0, true)
	draw_line(center + Vector2(-13.0, 13.0), center + Vector2(13.0, 13.0), Color("ef6b67"), 3.0, true)


func configure(display_name: String) -> void:
	tooltip_text = display_name
	accessibility_name = display_name
	queue_redraw()
