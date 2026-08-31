class_name NodeKindPaletteButton
extends Button

signal node_kind_selected(kind: DungeonMapGraphNodeKind.Value, selected: bool)

var _kind: DungeonMapGraphNodeKind.Value = DungeonMapGraphNodeKind.Value.PATH


func _ready() -> void:
	toggle_mode = true
	MapEditorPaletteStyle.apply(self)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(_on_pressed)


func _draw() -> void:
	var center := size * 0.5
	if _kind == DungeonMapGraphNodeKind.Value.FACILITY:
		var facility_rect := Rect2(center - Vector2.ONE * 17.0, Vector2.ONE * 34.0)
		draw_rect(facility_rect, Color("8b6fc2"), true)
		_draw_marker(center, "F", Color.WHITE)
		return
	match _kind:
		DungeonMapGraphNodeKind.Value.ENTRANCE:
			_draw_marker(center, "E", Color("5da5da"))
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			_draw_objective_room(center, Color("6f3f3d"), Color("ef8a78"))
		DungeonMapGraphNodeKind.Value.NEST:
			_draw_objective_room(center, Color("6b5730"), Color("f2c66d"))


func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := NodeKindPaletteButton.new()
	preview.configure(_kind, tooltip_text)
	var preview_size := Vector2(56.0, 56.0)
	preview.custom_minimum_size = preview_size
	preview.size = preview_size
	preview.position = -preview_size * 0.5
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_drag_preview(preview)
	return MapNodeKindPayload.new(_kind)


func configure(kind: DungeonMapGraphNodeKind.Value, display_name: String) -> void:
	assert(kind in [
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		DungeonMapGraphNodeKind.Value.NEST,
		DungeonMapGraphNodeKind.Value.FACILITY,
	], "special node kind is invalid")
	_kind = kind
	tooltip_text = display_name
	accessibility_name = display_name
	queue_redraw()


func get_kind() -> DungeonMapGraphNodeKind.Value:
	return _kind


func _draw_marker(center: Vector2, marker: String, color: Color) -> void:
	draw_circle(center, 14.0, color)
	var font := get_theme_default_font()
	var font_size := 18
	var text_size := font.get_string_size(marker, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(
		font,
		center - Vector2(text_size.x * 0.5, -text_size.y * 0.32),
		marker,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color("241d15")
	)


func _draw_objective_room(
	center: Vector2,
	fill_color: Color,
	border_color: Color
) -> void:
	var room_rect := Rect2(center - Vector2.ONE * 19.0, Vector2.ONE * 38.0)
	draw_rect(room_rect, fill_color, true)
	draw_rect(room_rect, border_color, false, 2.0)
	MapObjectiveRoomIconRenderer.draw_icon(self, center, 27.0, _kind)


func _on_pressed() -> void:
	node_kind_selected.emit(_kind, button_pressed)
