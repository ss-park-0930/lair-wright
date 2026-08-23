class_name MapEditorCanvas
extends Control

signal cell_pressed(grid_position: Vector2i, subcell_position: Vector2i, erase: bool)
signal path_piece_dropped(grid_position: Vector2i, piece_id: StringName)
signal room_dropped(grid_position: Vector2i, subcell_position: Vector2i, capacity: int)
signal node_kind_dropped(grid_position: Vector2i, kind: DungeonMapGraphNodeKind.Value)
signal tiles_move_requested(source_positions: Array[Vector2i], delta: Vector2i)
signal room_port_selected(room_id: StringName, port_direction: int)
signal room_passage_remove_requested(room_id: StringName, port_direction: int)
signal room_pair_passage_remove_requested(
	first_room_id: StringName,
	first_port_direction: int,
	second_room_id: StringName,
	second_port_direction: int
)
signal room_connection_target_selected(
	room_id: StringName,
	port_direction: int,
	path_position: Vector2i
)

const MIN_CELL_SIZE := 20.0
const MAX_CELL_SIZE := 256.0
const CELL_SUBDIVISIONS := 2
const PATH_COLOR := Color("e8d29d")

var _document: DungeonMapGraphDocument
var _path_piece_catalog: PathPieceCatalog
var _path_piece_auto_connector: PathPieceAutoConnector
var _dangling_path_eraser: DanglingPathEraser
var _facility_path_connection_policy: FacilityPathConnectionPolicy
var _path_marker_connection_policy: PathMarkerConnectionPolicy
var _room_placement_clearance_policy: RoomPlacementClearancePolicy
var _room_placement_planner: RoomPlacementPlanner
var _room_path_connection_policy: RoomPathConnectionPolicy
var _room_adjacency_policy: RoomAdjacencyPolicy
var _room_path_bridge_policy: RoomPathBridgePolicy
var _room_path_contact_policy: RoomPathContactPolicy
var _invalid_positions: Array[Vector2i] = []
var _selected_positions: Array[Vector2i] = []
var _cell_size := 30.0
var _alt_drag_anchor := Vector2i(-1, -1)
var _hovered_position := Vector2i(-1, -1)
var _hovered_subcell_position := Vector2i(-1, -1)
var _preview_kind: DungeonMapGraphNodeKind.Value = DungeonMapGraphNodeKind.Value.PATH
var _preview_piece_id := PrototypePathPieceCatalog.HORIZONTAL_ID
var _preview_room_capacity := 0
var _preview_path_eraser := false
var _preview_visible := true
var _marker_direction_selection_position := Vector2i(-1, -1)
var _room_connection_room_id: StringName = &""
var _room_connection_port_direction := 0
var _temporary_selection_active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	mouse_exited.connect(_on_mouse_exited)
	_update_modifier_cursor()


func _process(_delta: float) -> void:
	_update_modifier_cursor()


func _draw() -> void:
	if _document == null:
		return
	var canvas_size := Vector2(_document.grid_size) * _cell_size
	draw_rect(Rect2(Vector2.ZERO, canvas_size), Color("28231d"))
	_draw_dedicated_facility_zone()
	for x in range(_document.grid_size.x + 1):
		var line_x := float(x) * _cell_size
		draw_line(Vector2(line_x, 0.0), Vector2(line_x, canvas_size.y), Color(0.32, 0.28, 0.22, 0.34), 1.0)
	for y in range(_document.grid_size.y + 1):
		var line_y := float(y) * _cell_size
		draw_line(Vector2(0.0, line_y), Vector2(canvas_size.x, line_y), Color(0.32, 0.28, 0.22, 0.34), 1.0)
	for x in range(_document.grid_size.x):
		for y in range(_document.grid_size.y):
			var cell_origin := Vector2(x, y) * _cell_size
			_draw_cell_subdivision(cell_origin, Color(0.46, 0.41, 0.34, 0.42))
	for node in _document.nodes:
		if node.kind != DungeonMapGraphNodeKind.Value.ROOM:
			_draw_node(node)
	_draw_room_path_connections()
	_draw_room_adjacency_connections()
	for node in _document.nodes:
		if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			_draw_node(node)
	_draw_facility_path_connections()
	_draw_room_capacity_labels()
	_draw_hover_preview()
	_draw_room_connection_selection()
	_draw_marker_direction_selection()
	_draw_special_path_markers()
	for invalid_position in _invalid_positions:
		var invalid_rect := _get_invalid_outline_rect(invalid_position)
		draw_rect(invalid_rect.grow(-2.0), Color("df5f57"), false, 3.0)
	for selected_position in _selected_positions:
		var selected_node := _document.get_room_node_at(selected_position)
		var selected_rect := Rect2(Vector2(selected_position) * _cell_size, Vector2.ONE * _cell_size)
		if selected_node != null and selected_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			selected_rect = _get_room_rect(
				selected_node.grid_position,
				selected_node.room_capacity,
				selected_node.room_subcell_position
			)
		draw_rect(selected_rect.grow(-2.0), Color("62a8e5"), false, 3.0)


func _draw_dedicated_facility_zone() -> void:
	var zone_rect := _get_dedicated_facility_zone_rect()
	if zone_rect.size.x <= 0.0 or zone_rect.size.y <= 0.0:
		return
	draw_rect(zone_rect, Color(0.45, 0.32, 0.65, 0.16), true)
	draw_rect(zone_rect.grow(-2.0), Color(0.64, 0.48, 0.86, 0.72), false, 2.0)


func _get_dedicated_facility_zone_rect() -> Rect2:
	if _document == null:
		return Rect2()
	return Rect2(
		Vector2(_document.dedicated_facility_zone.position) * _cell_size,
		Vector2(_document.dedicated_facility_zone.size) * _cell_size
	)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion_event := event as InputEventMouseMotion
		mouse_default_cursor_shape = _resolve_modifier_cursor_shape(
			motion_event.alt_pressed,
			motion_event.shift_pressed,
			motion_event.ctrl_pressed
		)
		var next_hovered := _get_placement_grid_position(motion_event.position)
		var next_hovered_subcell := _get_subcell_position(motion_event.position)
		_hovered_position = next_hovered if _is_in_grid(next_hovered) else Vector2i(-1, -1)
		_hovered_subcell_position = next_hovered_subcell \
			if _is_in_subgrid(next_hovered_subcell) else Vector2i(-1, -1)
		queue_redraw()
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		mouse_default_cursor_shape = _resolve_modifier_cursor_shape(
			mouse_event.alt_pressed,
			mouse_event.shift_pressed,
			mouse_event.ctrl_pressed
		)
		if mouse_event.pressed and mouse_event.ctrl_pressed and mouse_event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var delta := 2.0 if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP else -2.0
			_cell_size = clampf(_cell_size + delta, MIN_CELL_SIZE, MAX_CELL_SIZE)
			_update_minimum_size()
			accept_event()
			return
		if mouse_event.pressed and mouse_event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var grid_position := _get_placement_grid_position(mouse_event.position)
			var subcell_position := _get_subcell_position(mouse_event.position)
			if _is_in_grid(grid_position):
				if mouse_event.button_index == MOUSE_BUTTON_RIGHT \
					and not _room_connection_room_id.is_empty() \
					and _is_path_node_center_hit(grid_position, mouse_event.position):
					cell_pressed.emit(grid_position, subcell_position, true)
					accept_event()
					return
				if mouse_event.button_index == MOUSE_BUTTON_RIGHT \
					and _try_request_room_passage_removal(mouse_event.position):
					accept_event()
					return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.alt_pressed:
					var interaction_position := _get_interaction_grid_position(mouse_event.position)
					_prepare_alt_drag(interaction_position)
					if _temporary_selection_active \
						and (_document.get_room_node_at(interaction_position) != null \
						or _document.get_path_marker_at(grid_position) != null):
						cell_pressed.emit(grid_position, subcell_position, false)
						accept_event()
					return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and not _room_connection_room_id.is_empty():
					var interaction_position := _get_interaction_grid_position(
						mouse_event.position
					)
					var clicked_room := _document.get_room_node_at(interaction_position)
					if clicked_room != null and clicked_room.id != _room_connection_room_id:
						cell_pressed.emit(grid_position, subcell_position, false)
						accept_event()
						return
					if _room_connection_port_direction == 0:
						var selected_direction := _get_room_port_direction_at(mouse_event.position)
						if PathDirection.is_valid(selected_direction) \
							and _can_select_room_port(selected_direction):
							room_port_selected.emit(_room_connection_room_id, selected_direction)
							accept_event()
							return
					else:
						room_connection_target_selected.emit(
							_room_connection_room_id,
							_room_connection_port_direction,
							grid_position
						)
						accept_event()
						return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT:
					var interaction_position := _get_interaction_grid_position(mouse_event.position)
					if _document.get_room_node_at(interaction_position) != null:
						cell_pressed.emit(grid_position, subcell_position, false)
						accept_event()
						return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and not _preview_path_eraser \
					and _preview_kind == DungeonMapGraphNodeKind.Value.ROOM \
					and not _can_place_room_at(
						subcell_position,
						_preview_room_capacity,
						[grid_position]
					):
					return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and not _preview_path_eraser \
					and _preview_kind == DungeonMapGraphNodeKind.Value.FACILITY \
					and not _can_place_facility_at(grid_position):
					return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and not _preview_path_eraser \
					and DungeonMapGraphNodeKind.is_path_node(_preview_kind) \
					and not _can_place_path_at(grid_position):
					return
				cell_pressed.emit(
					grid_position,
					subcell_position,
					mouse_event.button_index == MOUSE_BUTTON_RIGHT
				)
				accept_event()
		elif not mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_alt_drag_anchor = Vector2i(-1, -1)


func _update_modifier_cursor() -> void:
	mouse_default_cursor_shape = _resolve_modifier_cursor_shape(
		Input.is_key_pressed(KEY_ALT),
		Input.is_key_pressed(KEY_SHIFT),
		Input.is_key_pressed(KEY_CTRL)
	)


func _resolve_modifier_cursor_shape(
	alt_pressed: bool,
	_shift_pressed: bool,
	ctrl_pressed: bool
) -> Control.CursorShape:
	if alt_pressed:
		return Control.CURSOR_ARROW
	if ctrl_pressed:
		return Control.CURSOR_VSIZE
	return Control.CURSOR_ARROW


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _alt_drag_anchor == Vector2i(-1, -1) or _alt_drag_anchor not in _selected_positions:
		return null
	var payload := MapTileMovePayload.new(_selected_positions, _alt_drag_anchor)
	set_drag_preview(create_move_preview(_selected_positions))
	return payload


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	var grid_position := Vector2i(at_position / _cell_size)
	var subcell_position := _get_subcell_position(at_position)
	if data is MapTileMovePayload:
		var payload := data as MapTileMovePayload
		if payload.get_source_positions().size() != 1:
			return false
		for source_node in _document.get_nodes_at(payload.get_source_positions()[0]):
			if source_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
				return false
		var delta := grid_position - payload.get_anchor_position()
		for source_position in payload.get_source_positions():
			if not _is_in_grid(source_position + delta):
				return false
		return delta != Vector2i.ZERO
	if data is RoomTilePayload:
		return _is_in_grid(grid_position) and _can_place_room_at(
			subcell_position,
			(data as RoomTilePayload).get_capacity(),
			[grid_position]
		)
	if data is MapNodeKindPayload:
		var node_kind := (data as MapNodeKindPayload).get_kind()
		return _is_in_grid(grid_position) \
			and (node_kind != DungeonMapGraphNodeKind.Value.FACILITY \
				or _can_place_facility_at(grid_position)) \
			and (not DungeonMapGraphNodeKind.is_path_node(node_kind) \
				or _document.get_facility_node_at(grid_position) == null)
	if typeof(data) == TYPE_STRING_NAME and _path_piece_catalog != null:
		return _is_in_grid(grid_position) \
			and _document.get_facility_node_at(grid_position) == null \
			and _path_piece_catalog.has_definition(data as StringName)
	return false


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var grid_position := Vector2i(at_position / _cell_size)
	var subcell_position := _get_subcell_position(at_position)
	if not _can_drop_data(at_position, data):
		return
	if data is MapTileMovePayload:
		var payload := data as MapTileMovePayload
		var delta := grid_position - payload.get_anchor_position()
		tiles_move_requested.emit(payload.get_source_positions(), delta)
		_alt_drag_anchor = Vector2i(-1, -1)
	elif data is RoomTilePayload:
		room_dropped.emit(
			grid_position,
			subcell_position,
			(data as RoomTilePayload).get_capacity()
		)
	elif data is MapNodeKindPayload:
		node_kind_dropped.emit(grid_position, (data as MapNodeKindPayload).get_kind())
	elif typeof(data) == TYPE_STRING_NAME:
		path_piece_dropped.emit(grid_position, data as StringName)


func set_document(document: DungeonMapGraphDocument) -> void:
	_document = document
	_remove_missing_selections()
	_update_minimum_size()
	queue_redraw()


func get_document() -> DungeonMapGraphDocument:
	return _document


## Fits the authored grid to the available horizontal editor viewport.
func fit_to_width(available_width: float) -> void:
	if _document == null or _document.grid_size.x <= 0 or available_width <= 0.0:
		return
	_cell_size = clampf(
		available_width / float(_document.grid_size.x),
		MIN_CELL_SIZE,
		MAX_CELL_SIZE
	)
	_update_minimum_size()


## Returns the current square map-cell size after fit or manual zoom.
func get_cell_size() -> float:
	return _cell_size


func set_path_piece_catalog(path_piece_catalog: PathPieceCatalog) -> void:
	_path_piece_catalog = path_piece_catalog
	_path_piece_auto_connector = PathPieceAutoConnector.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_dangling_path_eraser = DanglingPathEraser.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_facility_path_connection_policy = FacilityPathConnectionPolicy.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_path_marker_connection_policy = PathMarkerConnectionPolicy.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_room_placement_clearance_policy = RoomPlacementClearancePolicy.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_room_placement_planner = RoomPlacementPlanner.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_room_path_connection_policy = RoomPathConnectionPolicy.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_room_adjacency_policy = RoomAdjacencyPolicy.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_room_path_bridge_policy = RoomPathBridgePolicy.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	_room_path_contact_policy = RoomPathContactPolicy.new(path_piece_catalog) \
		if path_piece_catalog != null else null
	queue_redraw()


func set_invalid_positions(invalid_positions: Array[Vector2i]) -> void:
	_invalid_positions = invalid_positions.duplicate()
	queue_redraw()


func set_hover_preview(
	kind: DungeonMapGraphNodeKind.Value,
	piece_id: StringName,
	room_capacity: int
) -> void:
	_preview_kind = kind
	_preview_piece_id = piece_id
	_preview_room_capacity = room_capacity
	_preview_path_eraser = false
	_preview_visible = true
	queue_redraw()


func set_path_eraser_preview() -> void:
	_preview_path_eraser = true
	_preview_visible = true
	queue_redraw()


func clear_hover_preview() -> void:
	_preview_path_eraser = false
	_preview_visible = false
	queue_redraw()


## Shows the eight adjacent cells available for a path-marker connection direction.
func begin_marker_direction_selection(marker_position: Vector2i) -> void:
	_marker_direction_selection_position = marker_position
	_preview_visible = false
	queue_redraw()


## Ends the second-click path-marker direction selection step.
func clear_marker_direction_selection() -> void:
	_marker_direction_selection_position = Vector2i(-1, -1)
	queue_redraw()


func begin_room_port_selection(room_id: StringName) -> void:
	_room_connection_room_id = room_id
	_room_connection_port_direction = 0
	_preview_visible = false
	queue_redraw()


func begin_room_path_selection(room_id: StringName, port_direction: int) -> void:
	_room_connection_room_id = room_id
	_room_connection_port_direction = port_direction
	_preview_visible = false
	queue_redraw()


func clear_room_connection_selection() -> void:
	_room_connection_room_id = &""
	_room_connection_port_direction = 0
	queue_redraw()


func get_selected_positions() -> Array[Vector2i]:
	return _selected_positions.duplicate()


func set_selected_positions(selected_positions: Array[Vector2i]) -> void:
	_selected_positions.clear()
	for position in selected_positions:
		if _document != null and _document.get_node_at(position) != null:
			_selected_positions.append(position)
			break
	queue_redraw()


func set_temporary_selection_active(active: bool) -> void:
	_temporary_selection_active = active


func refresh_selection() -> void:
	_remove_missing_selections()
	queue_redraw()


func create_move_preview(source_positions: Array[Vector2i]) -> MapEditorCanvas:
	var preview_document := DungeonMapGraphDocument.new()
	var existing_positions: Array[Vector2i] = []
	for source_position in source_positions:
		if _document != null and _document.get_node_at(source_position) != null:
			existing_positions.append(source_position)
	if existing_positions.is_empty():
		preview_document.grid_size = Vector2i.ONE
		var empty_preview := MapEditorCanvas.new()
		empty_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_preview.set_path_piece_catalog(_path_piece_catalog)
		empty_preview.set_document(preview_document)
		return empty_preview

	var minimum_position := existing_positions[0]
	var maximum_position := existing_positions[0]
	for position in existing_positions:
		minimum_position.x = mini(minimum_position.x, position.x)
		minimum_position.y = mini(minimum_position.y, position.y)
		maximum_position.x = maxi(maximum_position.x, position.x)
		maximum_position.y = maxi(maximum_position.y, position.y)
	var padding := Vector2i.ONE
	preview_document.grid_size = maximum_position - minimum_position + Vector2i.ONE + padding * 2
	var preview_positions: Array[Vector2i] = []
	for source_position in existing_positions:
		for source_node in _document.get_nodes_at(source_position):
			var preview_node := source_node.duplicate_document()
			preview_node.grid_position = source_position - minimum_position + padding
			if preview_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
				var room_offset := (minimum_position - padding) \
					* RoomFootprint.SUBCELLS_PER_MAP_CELL
				preview_node.room_subcell_position -= room_offset
			preview_document.nodes.append(preview_node)
			if preview_node.grid_position not in preview_positions:
				preview_positions.append(preview_node.grid_position)

	var preview := MapEditorCanvas.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.set_path_piece_catalog(_path_piece_catalog)
	preview.set_document(preview_document)
	preview.set_selected_positions(preview_positions)
	return preview


func _draw_node(node: DungeonMapGraphNodeDocument) -> void:
	var cell_origin := Vector2(node.grid_position) * _cell_size
	var cell_rect := Rect2(cell_origin, Vector2.ONE * _cell_size)
	var center := cell_rect.get_center()
	if node.kind == DungeonMapGraphNodeKind.Value.FACILITY:
		var is_active := _facility_path_connection_policy != null \
			and _facility_path_connection_policy.is_active(_document, node.grid_position)
		var facility_color := Color("8b6fc2") if is_active else Color("756b58")
		var marker_color := Color.WHITE if is_active else Color("d9b46c")
		draw_rect(cell_rect.grow(-5.0), facility_color, true)
		_draw_marker(center, "F", marker_color)
		return
	if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
		var room_rect := _get_room_rect(
			node.grid_position,
			node.room_capacity,
			node.room_subcell_position
		)
		draw_rect(room_rect, Color("4f8958"), true)
		draw_rect(room_rect, Color("a7c9a5"), false, 2.0)
	var definition := _path_piece_catalog.get_definition(node.path_piece_id) \
		if _path_piece_catalog != null and DungeonMapGraphNodeKind.is_path_node(node.kind) \
		else null
	if definition != null and not definition.is_blocker():
		_draw_path_connections(center, definition, PATH_COLOR, maxf(5.0, _cell_size * 0.22))
	elif definition != null:
		draw_rect(cell_rect.grow(-7.0), Color("5d5142"), true)



func _draw_room_capacity_labels() -> void:
	for room in _document.nodes:
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		var room_rect := _get_room_rect(
			room.grid_position,
			room.room_capacity,
			room.room_subcell_position
		)
		_draw_capacity(room_rect.get_center(), room.room_capacity, Color("f0f5dd"))


func _draw_marker(center: Vector2, marker: String, color: Color) -> void:
	var radius := maxf(7.0, _cell_size * 0.28)
	draw_circle(center, radius, color)
	var font := get_theme_default_font()
	var font_size := maxi(10, int(_cell_size * 0.38))
	var text_size := font.get_string_size(marker, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center - Vector2(text_size.x * 0.5, -text_size.y * 0.32), marker, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("241d15"))


func _draw_capacity(center: Vector2, capacity: int, color: Color) -> void:
	var font := get_theme_default_font()
	var font_size := maxi(10, int(_cell_size * 0.42))
	var value := str(capacity)
	var text_size := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var text_position := center - Vector2(text_size.x * 0.5, -text_size.y * 0.32)
	var outline_color := Color(0.08, 0.1, 0.07, 0.92)
	var outline_offsets: Array[Vector2] = [
		Vector2(-2.0, 0.0),
		Vector2(2.0, 0.0),
		Vector2(0.0, -2.0),
		Vector2(0.0, 2.0),
		Vector2(-1.5, -1.5),
		Vector2(1.5, -1.5),
		Vector2(-1.5, 1.5),
		Vector2(1.5, 1.5),
	]
	for offset in outline_offsets:
		draw_string(
			font,
			text_position + offset,
			value,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			outline_color
		)
	draw_string(
		font,
		text_position,
		value,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		color
	)


func _draw_path_connections(
	center: Vector2,
	definition: PathPieceDefinition,
	color: Color,
	width: float
) -> void:
	for direction in definition.get_connections():
		var offset := Vector2(PathDirection.get_offset(direction)) * (_cell_size * 0.5)
		draw_line(center, center + offset, color, width, true)
	draw_circle(center, width * 0.5, color, true, -1.0, true)


func _draw_cell_subdivision(cell_origin: Vector2, color: Color) -> void:
	var subdivision_size := _cell_size / float(CELL_SUBDIVISIONS)
	for subdivision_index in range(1, CELL_SUBDIVISIONS):
		var offset := subdivision_size * float(subdivision_index)
		draw_dashed_line(
			cell_origin + Vector2(offset, 1.0),
			cell_origin + Vector2(offset, _cell_size - 1.0),
			color,
			1.0,
			3.0
		)
		draw_dashed_line(
			cell_origin + Vector2(1.0, offset),
			cell_origin + Vector2(_cell_size - 1.0, offset),
			color,
			1.0,
			3.0
		)


func _draw_hover_preview() -> void:
	if not _preview_visible or _hovered_position == Vector2i(-1, -1) or _document == null:
		return
	if _preview_path_eraser:
		_draw_path_eraser_preview()
		return
	var cell_rect := Rect2(Vector2(_hovered_position) * _cell_size, Vector2.ONE * _cell_size)
	var center := cell_rect.get_center()
	var room_center := center
	if _preview_kind == DungeonMapGraphNodeKind.Value.FACILITY:
		var can_place := _can_place_facility_at(_hovered_position)
		var is_active := can_place and _facility_path_connection_policy.is_active(
			_document,
			_hovered_position
		)
		var fill_color := Color(0.55, 0.44, 0.76, 0.58) if is_active \
			else Color(0.46, 0.42, 0.34, 0.62) if can_place \
			else Color(0.78, 0.22, 0.2, 0.62)
		draw_rect(cell_rect.grow(-5.0), fill_color, true)
		var marker_color := Color(1.0, 1.0, 1.0, 0.8) \
			if is_active else Color(0.85, 0.71, 0.42, 0.85)
		_draw_marker(center, "F", marker_color)
		return
	if _preview_kind == DungeonMapGraphNodeKind.Value.ROOM:
		var can_place := _can_place_room_at(
			_hovered_subcell_position,
			_preview_room_capacity,
			[_hovered_position]
		)
		var room_rect := _get_room_rect(
			_hovered_position,
			_preview_room_capacity,
			_hovered_subcell_position
		)
		var fill_color := Color(0.31, 0.64, 0.38, 0.62) \
			if can_place else Color(0.78, 0.22, 0.2, 0.62)
		var border_color := Color(0.65, 0.79, 0.64, 0.72) \
			if can_place else Color(0.95, 0.4, 0.36, 0.85)
		draw_rect(room_rect, fill_color, true)
		draw_rect(room_rect, border_color, false, 2.0)
		room_center = room_rect.get_center()
		_draw_capacity(room_center, _preview_room_capacity, Color(0.94, 0.98, 0.88, 0.8))
		return
	if DungeonMapGraphNodeKind.is_path_node(_preview_kind):
		_draw_path_change_preview()
		return
	if DungeonMapGraphNodeKind.is_path_marker(_preview_kind):
		_draw_path_marker_preview(center, _preview_kind)


func _draw_path_marker_preview(
	center: Vector2,
	kind: DungeonMapGraphNodeKind.Value
) -> void:
	match kind:
		DungeonMapGraphNodeKind.Value.ENTRANCE:
			_draw_marker(center, "E", Color(0.36, 0.65, 0.85, 0.78))
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			_draw_marker(center, "H", Color(0.87, 0.4, 0.36, 0.78))
		DungeonMapGraphNodeKind.Value.NEST:
			_draw_marker(center, "N", Color(0.88, 0.71, 0.31, 0.78))


func _draw_path_eraser_preview() -> void:
	if _dangling_path_eraser == null:
		return
	var can_erase := _dangling_path_eraser.can_erase_at(_document, _hovered_position)
	var eraser_center := (Vector2(_hovered_position) + Vector2.ONE * 0.5) * _cell_size
	_draw_eraser_icon(eraser_center, 0.9 if can_erase else 0.38)
	if not can_erase:
		return
	var preview_document := _dangling_path_eraser.create_preview_document(
		_document,
		_hovered_position
	)
	if preview_document == null:
		return
	var positions: Array[Vector2i] = []
	for node in _document.nodes + preview_document.nodes:
		if DungeonMapGraphNodeKind.is_path_node(node.kind) and node.grid_position not in positions:
			positions.append(node.grid_position)
	for position in positions:
		var current := _document.get_path_node_at(position)
		var changed := preview_document.get_path_node_at(position)
		if _path_nodes_match(current, changed):
			continue
		_draw_removed_path_arms(current, changed)
		if changed != null:
			_draw_path_preview_node(changed, Color(0.35, 0.82, 0.95, 0.72))


func _draw_removed_path_arms(
	current: DungeonMapGraphNodeDocument,
	changed: DungeonMapGraphNodeDocument
) -> void:
	if current == null:
		return
	var current_definition := _path_piece_catalog.get_definition(current.path_piece_id)
	var changed_definition := _path_piece_catalog.get_definition(changed.path_piece_id) \
		if changed != null else null
	if current_definition == null:
		return
	var changed_mask := changed_definition.get_connection_mask() \
		if changed_definition != null else 0
	var removed_mask := current_definition.get_connection_mask() & ~changed_mask
	var center := (Vector2(current.grid_position) + Vector2.ONE * 0.5) * _cell_size
	var path_width := maxf(5.0, _cell_size * 0.22)
	for direction in PathDirection.get_all_values():
		if (removed_mask & direction) == 0:
			continue
		var end := center + Vector2(PathDirection.get_offset(direction)) * (_cell_size * 0.5)
		draw_line(center, end, Color(0.16, 0.14, 0.11, 0.94), path_width + 4.0, true)
		draw_line(center, end, Color(0.95, 0.3, 0.27, 0.78), 2.0, true)


func _draw_eraser_icon(center: Vector2, alpha: float) -> void:
	var points := PackedVector2Array([
		Vector2(-10.0, -5.0),
		Vector2(6.0, -5.0),
		Vector2(10.0, 5.0),
		Vector2(-6.0, 5.0),
	])
	for index in range(points.size()):
		points[index] = center + points[index].rotated(-PI * 0.25)
	draw_colored_polygon(points, Color(0.94, 0.56, 0.6, alpha))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(1.0, 0.95, 0.87, alpha), 2.0, true)


func _draw_path_change_preview() -> void:
	if _path_piece_catalog == null or _path_piece_auto_connector == null:
		return
	var preview_document := create_path_change_preview_document(
		_hovered_position,
		_preview_kind,
		_preview_piece_id
	)
	if preview_document == null:
		return
	var is_clear := _room_placement_clearance_policy != null \
		and _room_placement_clearance_policy.are_all_rooms_clear(preview_document)
	_draw_removed_room_path_connection_previews(preview_document)

	var positions: Array[Vector2i] = []
	for node in _document.nodes + preview_document.nodes:
		if DungeonMapGraphNodeKind.is_path_node(node.kind) and node.grid_position not in positions:
			positions.append(node.grid_position)
	for position in positions:
		var current := _document.get_path_node_at(position)
		var changed := preview_document.get_path_node_at(position)
		if _path_nodes_match(current, changed):
			if position == _hovered_position and changed != null:
				_draw_path_preview_node(
					changed,
					Color(0.35, 0.82, 0.95, 0.62) if is_clear \
					else Color(0.95, 0.27, 0.24, 0.62)
				)
			continue
		if changed == null:
			_draw_path_preview_node(current, Color(0.95, 0.27, 0.24, 0.5))
		else:
			var preview_color := (
				Color(0.35, 0.82, 0.95, 0.72) \
				if position == _hovered_position else Color(0.35, 0.82, 0.95, 0.52)
			) if is_clear else Color(0.95, 0.27, 0.24, 0.62)
			_draw_path_preview_node(changed, preview_color)


func _draw_removed_room_path_connection_previews(
	preview_document: DungeonMapGraphDocument
) -> void:
	if _room_path_connection_policy == null:
		return
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	var path_width := maxf(5.0, _cell_size * 0.22)
	for current_room in _document.nodes:
		if current_room.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		var preview_room := preview_document.get_node_by_id(current_room.id)
		if preview_room == null:
			continue
		for current_connection in current_room.room_entrance_connections:
			if _room_has_matching_connection(preview_room, current_connection):
				continue
			var start := _room_path_connection_policy.get_port_point(
				current_room,
				current_connection.port_direction
			) * subcell_size
			var end := _room_path_connection_policy.get_connection_point(
				current_room,
				current_connection.port_direction
			) * subcell_size
			draw_line(start, end, Color(0.16, 0.14, 0.11, 0.94), path_width + 4.0, true)
			draw_line(start, end, Color(0.95, 0.3, 0.27, 0.78), 2.0, true)


func _room_has_matching_connection(
	room: DungeonMapGraphNodeDocument,
	expected: RoomEntranceConnectionDocument
) -> bool:
	for connection in room.room_entrance_connections:
		if connection.port_direction == expected.port_direction \
			and connection.path_node_id == expected.path_node_id:
			return true
	return false


func create_path_change_preview_document(
	grid_position: Vector2i,
	kind: DungeonMapGraphNodeKind.Value,
	piece_id: StringName
) -> DungeonMapGraphDocument:
	if _document == null or _path_piece_auto_connector == null \
		or not DungeonMapGraphNodeKind.is_path_node(kind) \
		or _document.get_facility_node_at(grid_position) != null:
		return null
	var preview_document := _document.duplicate_document()
	var preview_node := preview_document.get_path_node_at(grid_position)
	var replaced_node: DungeonMapGraphNodeDocument = null
	if preview_node != null:
		replaced_node = preview_node.duplicate_document()
	else:
		preview_node = DungeonMapGraphNodeDocument.new()
		preview_node.id = &"preview_path_node"
		preview_node.grid_position = grid_position
		preview_document.nodes.append(preview_node)
	preview_node.kind = kind
	preview_node.path_piece_id = piece_id
	preview_node.room_capacity = 0
	preview_node.room_subcell_position = RoomFootprint.UNSET_SUBCELL_POSITION
	if replaced_node != null:
		_path_piece_auto_connector.disconnect_removed_piece(preview_document, replaced_node)
	_path_piece_auto_connector.connect_added_piece(preview_document, grid_position)
	if _room_path_contact_policy != null:
		_room_path_contact_policy.reconcile_path_room_contacts(
			preview_document,
			preview_node,
			replaced_node.path_piece_id if replaced_node != null else &""
		)
	if _room_path_bridge_policy != null:
		_room_path_bridge_policy.connect_rooms_to_paths(preview_document)
	return preview_document


func _draw_path_preview_node(node: DungeonMapGraphNodeDocument, color: Color) -> void:
	if node == null:
		return
	var definition := _path_piece_catalog.get_definition(node.path_piece_id)
	if definition == null:
		return
	var center := (Vector2(node.grid_position) + Vector2.ONE * 0.5) * _cell_size
	_draw_path_connections(center, definition, color, maxf(7.0, _cell_size * 0.28))
	match node.kind:
		DungeonMapGraphNodeKind.Value.ENTRANCE:
			_draw_marker(center, "E", Color(0.36, 0.65, 0.85, color.a))
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			_draw_marker(center, "H", Color(0.87, 0.4, 0.36, color.a))
		DungeonMapGraphNodeKind.Value.NEST:
			_draw_marker(center, "N", Color(0.88, 0.71, 0.31, color.a))


func _path_nodes_match(
	first: DungeonMapGraphNodeDocument,
	second: DungeonMapGraphNodeDocument
) -> bool:
	if first == null or second == null:
		return first == second
	return first.kind == second.kind and first.path_piece_id == second.path_piece_id


func _draw_room_path_connections() -> void:
	if _room_path_connection_policy == null:
		return
	for room in _document.nodes:
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		for connection in room.room_entrance_connections:
			if not _room_path_connection_policy.is_connection_valid(
				_document,
				room,
				connection
			):
				continue
			var path_node := _document.get_node_by_id(connection.path_node_id)
			_draw_room_connection(
				_room_path_connection_policy.get_port_point(room, connection.port_direction),
				_room_path_connection_policy.get_connection_point(
					room,
					connection.port_direction
				),
				PATH_COLOR
			)


func _draw_room_adjacency_connections() -> void:
	if _room_adjacency_policy == null or _room_path_connection_policy == null:
		return
	for connection in _room_adjacency_policy.get_connections(_document):
		var first_room := _document.get_node_by_id(connection.first_room_id)
		var second_room := _document.get_node_by_id(connection.second_room_id)
		if first_room == null or second_room == null:
			continue
		_draw_room_connection(
			_room_path_connection_policy.get_port_point(
				first_room,
				connection.first_port_direction
			),
			_room_path_connection_policy.get_port_point(
				second_room,
				connection.second_port_direction
			),
			PATH_COLOR
		)


func _draw_room_connection(
	port_point: Vector2,
	path_point: Vector2,
	color: Color,
	show_port_marker: bool = false
) -> void:
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	var port_marker := port_point * subcell_size
	var path_marker := path_point * subcell_size
	var width := maxf(5.0, _cell_size * 0.22)
	draw_line(port_marker, path_marker, color, width, true)
	draw_circle(port_marker, width * 0.5, color, true, -1.0, true)
	draw_circle(path_marker, width * 0.5, color, true, -1.0, true)
	if show_port_marker:
		draw_circle(port_marker, maxf(4.0, _cell_size * 0.12), color)
		draw_circle(port_marker, maxf(1.5, _cell_size * 0.045), Color("28231d"))


func _try_request_room_passage_removal(local_position: Vector2) -> bool:
	if _document == null or _room_path_connection_policy == null:
		return false
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	var hit_distance := maxf(5.0, _cell_size * 0.16)
	for room in _document.nodes:
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		for connection in room.room_entrance_connections:
			if not _room_path_connection_policy.is_connection_valid(
				_document,
				room,
				connection
			):
				continue
			var passage_start := _room_path_connection_policy.get_port_point(
				room,
				connection.port_direction
			) * subcell_size
			var passage_end := _room_path_connection_policy.get_connection_point(
				room,
				connection.port_direction
			) * subcell_size
			if _get_point_segment_distance(
				local_position,
				passage_start,
				passage_end
			) <= hit_distance:
				room_passage_remove_requested.emit(room.id, connection.port_direction)
				return true
	if _room_adjacency_policy == null:
		return false
	for connection in _room_adjacency_policy.get_connections(_document):
		var first_room := _document.get_node_by_id(connection.first_room_id)
		var second_room := _document.get_node_by_id(connection.second_room_id)
		if first_room == null or second_room == null:
			continue
		var passage_start := _room_path_connection_policy.get_port_point(
			first_room,
			connection.first_port_direction
		) * subcell_size
		var passage_end := _room_path_connection_policy.get_port_point(
			second_room,
			connection.second_port_direction
		) * subcell_size
		if _get_point_segment_distance(
			local_position,
			passage_start,
			passage_end
		) <= hit_distance:
			room_pair_passage_remove_requested.emit(
				connection.first_room_id,
				connection.first_port_direction,
				connection.second_room_id,
				connection.second_port_direction
			)
			return true
	return false


func _get_point_segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	if segment.is_zero_approx():
		return point.distance_to(start)
	var amount := clampf((point - start).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(start + segment * amount)


func _draw_room_connection_selection() -> void:
	if _room_connection_room_id.is_empty() or _room_path_connection_policy == null:
		return
	var room := _document.get_node_by_id(_room_connection_room_id)
	if room == null or room.kind != DungeonMapGraphNodeKind.Value.ROOM:
		return
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	if _room_connection_port_direction == 0:
		for direction in PathDirection.get_all_values():
			var occupied := _room_adjacency_policy != null \
				and _room_adjacency_policy.has_connection_at(
					_document,
					room.id,
					direction
				)
			for connection in room.room_entrance_connections:
				if connection.port_direction == direction:
					occupied = true
					break
			var can_connect := not _room_path_connection_policy.get_connectable_path_nodes(
				_document,
				room,
				direction
			).is_empty()
			var port_point := _room_path_connection_policy.get_port_point(room, direction) \
				* subcell_size
			var color := Color(0.2, 0.58, 0.95, 0.96) if occupied \
				else Color(0.3, 0.85, 0.95, 0.92) if can_connect \
				else Color(0.95, 0.38, 0.3, 0.9)
			if occupied:
				draw_circle(port_point, maxf(5.0, _cell_size * 0.13), color)
			else:
				draw_circle(
					port_point,
					maxf(5.0, _cell_size * 0.13),
					color,
					false,
					2.0
				)
		return
	var port_point := _room_path_connection_policy.get_port_point(
		room,
		_room_connection_port_direction
	)
	var selected_port_marker := port_point * subcell_size
	var selected_color := Color(0.3, 0.9, 0.98, 0.96)
	draw_circle(selected_port_marker, maxf(6.0, _cell_size * 0.15), selected_color)
	draw_circle(
		selected_port_marker,
		maxf(2.0, _cell_size * 0.055),
		Color("28231d")
	)
	for candidate in _document.nodes:
		if not DungeonMapGraphNodeKind.is_path_node(candidate.kind) \
			or not _room_path_connection_policy.can_connect(
				_document,
				room,
				_room_connection_port_direction,
				candidate
			):
			continue
		var candidate_rect := Rect2(
			Vector2(candidate.grid_position) * _cell_size,
			Vector2.ONE * _cell_size
		)
		draw_rect(candidate_rect.grow(-3.0), Color(0.3, 0.9, 0.98, 0.88), false, 3.0)
		var connection_marker := _room_path_connection_policy.get_connection_point(
			room,
			_room_connection_port_direction
		) * subcell_size
		draw_circle(connection_marker, maxf(4.0, _cell_size * 0.1), selected_color)
	var path_node := _document.get_path_node_at(_hovered_position)
	if path_node == null:
		return
	var can_connect := _room_path_connection_policy.can_connect(
		_document,
		room,
		_room_connection_port_direction,
		path_node
	)
	_draw_room_connection(
		port_point,
		_room_path_connection_policy.get_connection_point(
			room,
			_room_connection_port_direction
		),
		Color(0.3, 0.9, 0.98, 0.72) if can_connect else Color(0.95, 0.3, 0.27, 0.72),
		true
	)


func _get_room_port_direction_at(local_position: Vector2) -> int:
	var room := _document.get_node_by_id(_room_connection_room_id)
	if room == null or room.kind != DungeonMapGraphNodeKind.Value.ROOM:
		return 0
	var room_rect := _get_room_rect(
		room.grid_position,
		room.room_capacity,
		room.room_subcell_position
	)
	if not room_rect.grow(maxf(4.0, _cell_size * 0.14)).has_point(local_position):
		return 0
	var delta := local_position - room_rect.get_center()
	if delta.length_squared() <= 0.001:
		return 0
	var normalized := delta.normalized()
	var result := 0
	var best_dot := -2.0
	for direction in PathDirection.get_all_values():
		var candidate := Vector2(PathDirection.get_offset(direction)).normalized()
		var candidate_dot := normalized.dot(candidate)
		if candidate_dot > best_dot:
			best_dot = candidate_dot
			result = direction
	return result


func _can_select_room_port(direction: int) -> bool:
	if _document == null or _room_path_connection_policy == null \
		or not PathDirection.is_valid(direction):
		return false
	var room := _document.get_node_by_id(_room_connection_room_id)
	if room == null or room.kind != DungeonMapGraphNodeKind.Value.ROOM:
		return false
	if _room_adjacency_policy != null \
		and _room_adjacency_policy.has_connection_at(_document, room.id, direction):
		return false
	for connection in room.room_entrance_connections:
		if connection.port_direction == direction:
			return true
	return not _room_path_connection_policy.get_connectable_path_nodes(
		_document,
		room,
		direction
	).is_empty()


func _draw_facility_path_connections() -> void:
	if _facility_path_connection_policy == null:
		return
	for facility in _document.nodes:
		if facility.kind != DungeonMapGraphNodeKind.Value.FACILITY:
			continue
		for port in _facility_path_connection_policy.get_connected_ports(
			_document,
			facility.grid_position
		):
			var path_center := (Vector2(port.x, port.y) + Vector2.ONE * 0.5) * _cell_size
			var contact_marker := path_center \
				+ Vector2(PathDirection.get_offset(port.z)) * (_cell_size * 0.5)
			draw_circle(contact_marker, maxf(3.5, _cell_size * 0.11), Color(0.25, 0.85, 0.95, 0.95))
			draw_circle(contact_marker, maxf(1.5, _cell_size * 0.045), Color("28231d"))


func _draw_special_path_markers() -> void:
	for node in _document.nodes:
		var center := (Vector2(node.grid_position) + Vector2.ONE * 0.5) * _cell_size
		if DungeonMapGraphNodeKind.is_path_marker(node.kind) \
			and PathDirection.is_valid(node.marker_connection_direction):
			var connection_end := center \
				+ Vector2(PathDirection.get_offset(node.marker_connection_direction)) \
				* (_cell_size * 0.5)
			draw_line(
				center,
				connection_end,
				PATH_COLOR,
				maxf(5.0, _cell_size * 0.22),
				true
			)
		match node.kind:
			DungeonMapGraphNodeKind.Value.ENTRANCE:
				_draw_marker(center, "E", Color("5da5da"))
			DungeonMapGraphNodeKind.Value.HERO_GUARD:
				_draw_marker(center, "H", Color("df665d"))
			DungeonMapGraphNodeKind.Value.NEST:
				_draw_marker(center, "N", Color("e0b44f"))


func _draw_marker_direction_selection() -> void:
	if _marker_direction_selection_position == Vector2i(-1, -1):
		return
	var marker := _document.get_path_marker_at(_marker_direction_selection_position)
	if marker == null or _path_marker_connection_policy == null:
		return
	var marker_center := (
		Vector2(_marker_direction_selection_position) + Vector2.ONE * 0.5
	) * _cell_size
	for direction in PathDirection.get_all_values():
		var target_position := _marker_direction_selection_position \
			+ PathDirection.get_offset(direction)
		if not _is_in_grid(target_position):
			continue
		var target_center := (Vector2(target_position) + Vector2.ONE * 0.5) * _cell_size
		var is_hovered := target_position == _hovered_position
		var is_connected := marker.marker_connection_direction == direction
		var can_connect := _path_marker_connection_policy.can_connect_direction(
			_document,
			marker,
			direction
		)
		var direction_color := Color(0.95, 0.38, 0.3, 0.94) if is_connected \
			else Color(0.3, 0.85, 0.95, 0.92)
		var port_center := marker_center \
			+ Vector2(PathDirection.get_offset(direction)).normalized() \
			* maxf(8.0, _cell_size * 0.28)
		if is_connected:
			draw_circle(port_center, maxf(5.0, _cell_size * 0.13), direction_color)
		elif can_connect:
			draw_circle(port_center, maxf(5.0, _cell_size * 0.13), direction_color, false, 2.0)
		if can_connect or is_connected:
			var target_rect := Rect2(
				Vector2(target_position) * _cell_size,
				Vector2.ONE * _cell_size
			)
			draw_rect(target_rect.grow(-3.0), direction_color, false, 3.0)
		if is_hovered and (can_connect or is_connected):
			draw_line(
				marker_center,
				marker_center + Vector2(PathDirection.get_offset(direction)) * (_cell_size * 0.5),
				direction_color,
				maxf(5.0, _cell_size * 0.22),
				true
			)


func _can_place_facility_at(grid_position: Vector2i) -> bool:
	return _document != null \
		and _facility_path_connection_policy != null \
		and _facility_path_connection_policy.can_place_at(_document, grid_position)


func _can_place_path_at(grid_position: Vector2i) -> bool:
	var preview := create_path_change_preview_document(
		grid_position,
		_preview_kind,
		_preview_piece_id
	)
	return preview != null \
		and _room_placement_clearance_policy != null \
		and _room_placement_clearance_policy.are_all_rooms_clear(preview)


func _update_minimum_size() -> void:
	if _document == null:
		return
	custom_minimum_size = Vector2(_document.grid_size) * _cell_size
	queue_redraw()


func _get_room_rect(
	grid_position: Vector2i,
	capacity: int,
	stored_subcell_position: Vector2i = RoomFootprint.UNSET_SUBCELL_POSITION
) -> Rect2:
	var anchor_subcell := RoomFootprint.resolve_anchor_subcell(
		grid_position,
		stored_subcell_position
	)
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	var side := subcell_size * float(RoomFootprint.get_side_in_subcells(capacity))
	return Rect2(Vector2(anchor_subcell) * subcell_size, Vector2.ONE * side)


func _get_invalid_outline_rect(invalid_position: Vector2i) -> Rect2:
	var default_rect := Rect2(
		Vector2(invalid_position) * _cell_size,
		Vector2.ONE * _cell_size
	)
	if _document == null:
		return default_rect
	var invalid_room := _document.get_room_node_at(invalid_position)
	if invalid_room == null:
		return default_rect
	return _get_room_rect(
		invalid_room.grid_position,
		invalid_room.room_capacity,
		invalid_room.room_subcell_position
	)


func _can_place_room_at(
	room_anchor: Vector2i,
	room_capacity: int,
	ignored_positions: Array[Vector2i]
) -> bool:
	if _document == null or _room_placement_clearance_policy == null:
		return false
	var ignored_room_id: StringName = &""
	for existing in _document.nodes:
		if existing.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		var existing_anchor := RoomFootprint.resolve_anchor_subcell(
			existing.grid_position,
			existing.room_subcell_position
		)
		if existing.grid_position in ignored_positions and existing_anchor == room_anchor:
			ignored_room_id = existing.id
			break
	if ignored_room_id.is_empty() and _room_placement_planner != null:
		return _room_placement_planner.create_document(
			_document,
			Vector2i(room_anchor / RoomFootprint.SUBCELLS_PER_MAP_CELL),
			room_anchor,
			room_capacity,
			&"room_placement_preview"
		) != null
	return _room_placement_clearance_policy.can_place(
		_document,
		room_anchor,
		room_capacity,
		ignored_room_id
	)


func _get_interaction_grid_position(local_position: Vector2) -> Vector2i:
	if _document != null:
		for index in range(_document.nodes.size() - 1, -1, -1):
			var node := _document.nodes[index]
			if node.kind == DungeonMapGraphNodeKind.Value.ROOM \
				and _get_room_rect(
					node.grid_position,
					node.room_capacity,
					node.room_subcell_position
				).has_point(local_position):
				return node.grid_position
	return Vector2i(local_position / _cell_size)


func _get_placement_grid_position(local_position: Vector2) -> Vector2i:
	return Vector2i(local_position / _cell_size)


func _get_subcell_position(local_position: Vector2) -> Vector2i:
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	return Vector2i(local_position / subcell_size)


func _is_path_node_center_hit(grid_position: Vector2i, local_position: Vector2) -> bool:
	if _document == null or _document.get_path_node_at(grid_position) == null:
		return false
	var path_center := (Vector2(grid_position) + Vector2.ONE * 0.5) * _cell_size
	return local_position.distance_to(path_center) <= maxf(5.0, _cell_size * 0.18)


func _prepare_alt_drag(grid_position: Vector2i) -> void:
	if _document == null or _document.get_node_at(grid_position) == null:
		_alt_drag_anchor = Vector2i(-1, -1)
		return
	for node in _document.get_nodes_at(grid_position):
		if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			_selected_positions = [grid_position]
			_alt_drag_anchor = Vector2i(-1, -1)
			queue_redraw()
			return
	if grid_position not in _selected_positions:
		_selected_positions = [grid_position]
	_alt_drag_anchor = grid_position
	queue_redraw()


func _remove_missing_selections() -> void:
	if _document == null:
		_selected_positions.clear()
		return
	for index in range(_selected_positions.size() - 1, -1, -1):
		if _document.get_node_at(_selected_positions[index]) == null:
			_selected_positions.remove_at(index)


func _on_mouse_exited() -> void:
	_hovered_position = Vector2i(-1, -1)
	_hovered_subcell_position = Vector2i(-1, -1)
	queue_redraw()


func _is_in_grid(grid_position: Vector2i) -> bool:
	return _document != null \
		and grid_position.x >= 0 and grid_position.y >= 0 \
		and grid_position.x < _document.grid_size.x \
		and grid_position.y < _document.grid_size.y


func _is_in_subgrid(subcell_position: Vector2i) -> bool:
	return _document != null \
		and subcell_position.x >= 0 and subcell_position.y >= 0 \
		and subcell_position.x < _document.grid_size.x * RoomFootprint.SUBCELLS_PER_MAP_CELL \
		and subcell_position.y < _document.grid_size.y * RoomFootprint.SUBCELLS_PER_MAP_CELL
