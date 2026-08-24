class_name TileBuffVisibilityButton
extends Button


func _init() -> void:
	toggle_mode = true


func _ready() -> void:
	custom_minimum_size = Vector2(36.0, 32.0)
	text = ""
	queue_redraw()


func _toggled(_toggled_on: bool) -> void:
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var eye_color := Color(0.88, 0.88, 0.84, 0.95) if button_pressed \
		else Color(0.45, 0.45, 0.43, 0.8)
	var half_width := minf(size.x * 0.30, 10.0)
	var half_height := minf(size.y * 0.20, 6.0)
	var points := PackedVector2Array([
		center - Vector2(half_width, 0.0),
		center - Vector2(0.0, half_height),
		center + Vector2(half_width, 0.0),
		center + Vector2(0.0, half_height),
	])
	draw_polyline(points, eye_color, 2.0, true)
	draw_line(points[3], points[0], eye_color, 2.0, true)
	draw_circle(center, 3.0, eye_color)
	if not button_pressed:
		draw_line(
			center - Vector2(half_width, half_height),
			center + Vector2(half_width, half_height),
			Color(0.93, 0.34, 0.32, 0.95),
			2.0,
			true
		)
