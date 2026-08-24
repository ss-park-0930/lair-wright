class_name RoomPaletteButton
extends Button

signal room_selected(capacity: int, selected: bool)

var _capacity: int


func _ready() -> void:
	toggle_mode = true
	MapEditorPaletteStyle.apply(self)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(_on_pressed)


func _draw() -> void:
	if _capacity <= 0:
		return
	var available_side := minf(size.x, size.y) - 10.0
	var room_side := available_side * float(RoomFootprint.get_side_in_subcells(_capacity)) / 6.0
	var room_rect := Rect2((size - Vector2.ONE * room_side) * 0.5, Vector2.ONE * room_side)
	draw_rect(room_rect, Color("70bd7a"), true)
	draw_rect(room_rect, Color("d9f0d5"), false, 2.0)
	var center := room_rect.get_center()
	var font := get_theme_default_font()
	var font_size := maxi(9, int(room_side * 0.42))
	var value := str(_capacity)
	var text_size := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center - Vector2(text_size.x * 0.5, -text_size.y * 0.32), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("1d291d"))


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _capacity <= 0:
		return null
	var preview := RoomPaletteButton.new()
	preview.configure(_capacity, tooltip_text)
	var preview_size := Vector2(56.0, 56.0)
	preview.custom_minimum_size = preview_size
	preview.size = preview_size
	preview.position = -preview_size * 0.5
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_drag_preview(preview)
	return RoomTilePayload.new(_capacity)


func configure(capacity: int, display_name: String) -> void:
	assert(capacity in PackedInt32Array([1, 3, 5]), "room capacity is invalid")
	_capacity = capacity
	tooltip_text = display_name
	accessibility_name = display_name
	queue_redraw()


func get_capacity() -> int:
	return _capacity


func _on_pressed() -> void:
	room_selected.emit(_capacity, button_pressed)
