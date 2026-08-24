class_name PathPiecePaletteButton
extends Button

signal piece_selected(piece_id: StringName, selected: bool)

var _definition: PathPieceDefinition


func _ready() -> void:
	toggle_mode = true
	MapEditorPaletteStyle.apply(self)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(_on_pressed)


func _draw() -> void:
	if _definition == null:
		return
	var center := size * 0.5
	var path_width := 7.0
	for direction in _definition.get_connections():
		var offset := Vector2(PathDirection.get_offset(direction))
		offset *= minf(size.x, size.y) * 0.44
		draw_line(center, center + offset, Color("e8d29d"), path_width, true)
	draw_circle(center, path_width * 0.5, Color("e8d29d"), true, -1.0, true)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _definition == null:
		return null
	var preview := PathPiecePaletteButton.new()
	preview.configure(_definition, tooltip_text)
	var preview_size := Vector2(56.0, 56.0)
	preview.custom_minimum_size = preview_size
	preview.size = preview_size
	preview.position = -preview_size * 0.5
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_drag_preview(preview)
	return _definition.get_id()


func configure(definition: PathPieceDefinition, display_name: String) -> void:
	assert(definition != null, "path piece definition is required")
	_definition = definition
	tooltip_text = display_name
	accessibility_name = display_name
	queue_redraw()


func get_piece_id() -> StringName:
	return _definition.get_id() if _definition != null else &""


func _on_pressed() -> void:
	if _definition != null:
		piece_selected.emit(_definition.get_id(), button_pressed)
