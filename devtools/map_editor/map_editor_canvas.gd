class_name MapEditorCanvas
extends Control

const ENTRANCE_BOUNDARY_POLICY := preload(
	"res://features/dungeon/infrastructure/authoring/entrance_boundary_policy.gd"
)

signal cell_pressed(grid_position: Vector2i, subcell_position: Vector2i, erase: bool)
signal path_piece_dropped(grid_position: Vector2i, piece_id: StringName)
signal room_dropped(grid_position: Vector2i, subcell_position: Vector2i, capacity: int)
signal node_kind_dropped(grid_position: Vector2i, kind: DungeonMapGraphNodeKind.Value)
signal node_erase_requested(node_id: StringName)
signal tile_buff_stroke_started(grid_position: Vector2i, removes: bool)
signal tile_buff_stroke_extended(grid_position: Vector2i)
signal tile_buff_stroke_ended
signal tile_buff_cell_selected(grid_position: Vector2i)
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
const ROOM_PLACEMENT_PREVIEW_ID := &"room_placement_preview"

var _document: DungeonMapGraphDocument
var _path_piece_catalog: PathPieceCatalog
var _path_piece_auto_connector: PathPieceAutoConnector
var _node_deletion_planner: MapNodeDeletionPlanner
var _dangling_path_eraser: DanglingPathEraser
var _facility_path_connection_policy: FacilityPathConnectionPolicy
var _path_marker_connection_policy: PathMarkerConnectionPolicy
var _room_placement_clearance_policy: RoomPlacementClearancePolicy
var _room_placement_planner: RoomPlacementPlanner
var _room_path_connection_policy: RoomPathConnectionPolicy
var _room_adjacency_policy: RoomAdjacencyPolicy
var _room_path_bridge_policy: RoomPathBridgePolicy
var _room_path_contact_policy: RoomPathContactPolicy
var _room_passage_limit_policy: RoomPassageLimitPolicy
var _objective_room_placement_policy := ObjectiveRoomPlacementPolicy.new()
var _invalid_positions: Array[Vector2i] = []
var _selected_positions: Array[Vector2i] = []
var _cell_size := 30.0
var _hovered_position := Vector2i(-1, -1)
var _hovered_subcell_position := Vector2i(-1, -1)
var _hovered_cursor_position := Vector2.ZERO
var _hovered_room_anchor := Vector2i(-1, -1)
var _preview_kind: DungeonMapGraphNodeKind.Value = DungeonMapGraphNodeKind.Value.PATH
var _preview_piece_id := PrototypePathPieceCatalog.HORIZONTAL_ID
var _preview_room_capacity := 0
var _preview_node_eraser := false
var _preview_path_eraser := false
var _preview_visible := true
var _marker_direction_selection_position := Vector2i(-1, -1)
var _room_connection_room_id: StringName = &""
var _room_connection_port_direction := 0
var _temporary_selection_active := false
var _tile_buff_editing_active := false
var _tile_buff_selection_mode := false
var _selected_tile_buff_position := Vector2i(-1, -1)
var _tile_buff_visual_catalog: PrototypeTileBuffVisualCatalog
var _hidden_tile_buff_ids: Array[StringName] = []
var _tile_buffs_visible := true
var _active_tile_buff_id: StringName = &""
var _tile_buff_stroke_active := false
var _tile_buff_stroke_last_position := Vector2i(-1, -1)
var _tile_buff_stroke_removes := false
var _tile_buff_remove_modifier_active := false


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
	var canvas_rect := Rect2(Vector2.ZERO, canvas_size)
	draw_rect(canvas_rect, Color("28231d"))
	_draw_dedicated_facility_zone()
	_draw_editor_grid(canvas_size)
	for node in _document.nodes:
		if node.kind != DungeonMapGraphNodeKind.Value.ROOM:
			_draw_node(node)
	_draw_room_path_connections()
	_draw_room_adjacency_connections()
	for node in _document.nodes:
		if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			_draw_node(node)
	_draw_facility_path_connections()
	_draw_tile_buffs()
	_draw_tile_buff_brush_preview()
	_draw_room_capacity_labels()
	_draw_special_path_markers()
	_draw_room_connection_selection()
	_draw_marker_direction_selection()
	for invalid_position in _invalid_positions:
		var invalid_rect := _get_invalid_outline_rect(invalid_position)
		draw_rect(invalid_rect.grow(-2.0), Color("df5f57"), false, 3.0)
	for selected_position in _selected_positions:
		var selected_node := _document.get_room_node_at(selected_position)
		var selected_rect := Rect2(Vector2(selected_position) * _cell_size, Vector2.ONE * _cell_size)
		if selected_node != null and DungeonMapGraphNodeKind.is_room_node(selected_node.kind):
			selected_rect = _get_room_rect(
				selected_node.grid_position,
				selected_node.room_capacity,
				selected_node.room_subcell_position
			)
		else:
			selected_node = _document.get_path_marker_at(selected_position)
			if (
				selected_node != null
				and DungeonMapGraphNodeKind.is_objective_room(selected_node.kind)
			):
				selected_rect = _get_objective_room_rect(selected_node.grid_position)
		draw_rect(selected_rect.grow(-2.0), Color("62a8e5"), false, 3.0)
	if _selected_tile_buff_position != Vector2i(-1, -1):
		var buff_selection_rect := Rect2(
			Vector2(_selected_tile_buff_position) * _cell_size,
			Vector2.ONE * _cell_size
		)
		draw_rect(buff_selection_rect.grow(-2.0), Color("55c8e8"), false, 3.0)
	if _tile_buff_editing_active and _hovered_position != Vector2i(-1, -1):
		var buff_hover_rect := Rect2(
			Vector2(_hovered_position) * _cell_size,
			Vector2.ONE * _cell_size
		)
		draw_rect(buff_hover_rect.grow(-4.0), Color(0.52, 0.9, 1.0, 0.72), false, 2.0)
	_draw_hover_preview()


func _draw_dedicated_facility_zone() -> void:
	var zone_rect := _get_dedicated_facility_zone_rect()
	if zone_rect.size.x <= 0.0 or zone_rect.size.y <= 0.0:
		return
	draw_rect(zone_rect, Color(0.45, 0.32, 0.65, 0.16), true)
	draw_rect(zone_rect.grow(-2.0), Color(0.64, 0.48, 0.86, 0.72), false, 2.0)


func _draw_editor_grid(canvas_size: Vector2) -> void:
	for x in range(_document.grid_size.x + 1):
		var line_x := float(x) * _cell_size
		draw_line(
			Vector2(line_x, 0.0),
			Vector2(line_x, canvas_size.y),
			Color(0.32, 0.28, 0.22, 0.34),
			1.0
		)
	for y in range(_document.grid_size.y + 1):
		var line_y := float(y) * _cell_size
		draw_line(
			Vector2(0.0, line_y),
			Vector2(canvas_size.x, line_y),
			Color(0.32, 0.28, 0.22, 0.34),
			1.0
		)
	for x in range(_document.grid_size.x):
		for y in range(_document.grid_size.y):
			var cell_origin := Vector2(x, y) * _cell_size
			_draw_cell_subdivision(cell_origin, Color(0.46, 0.41, 0.34, 0.42))


func _draw_tile_buffs() -> void:
	if not _tile_buffs_visible \
		or _document == null or _tile_buff_visual_catalog == null:
		return
	for tile_buff_set in _document.tile_buff_sets:
		var base_rect := Rect2(
			Vector2(tile_buff_set.grid_position) * _cell_size,
			Vector2.ONE * _cell_size
		)
		var visible_buffs: Array[DungeonMapTileBuffDocument] = []
		var visible_index := 0
		for buff in tile_buff_set.buffs:
			if buff.buff_id in _hidden_tile_buff_ids:
				continue
			visible_buffs.append(buff)
			var definition := _tile_buff_visual_catalog.get_definition_or_fallback(
				buff.buff_id,
				buff.buff_type
			)
			var inset := minf(3.0 + float(visible_index) * 2.5, _cell_size * 0.28)
			TileBuffPatternRenderer.draw_pattern(
				self,
				base_rect.grow(-inset),
				definition,
				_get_tile_buff_draw_alpha(buff.buff_id)
			)
			visible_index += 1
		_draw_tile_buff_icons(base_rect, visible_buffs)


func _draw_tile_buff_icons(
	base_rect: Rect2,
	visible_buffs: Array[DungeonMapTileBuffDocument]
) -> void:
	if visible_buffs.is_empty():
		return
	var column_count := 1
	if visible_buffs.size() > 1 and visible_buffs.size() <= 4:
		column_count = 2
	elif visible_buffs.size() > 4:
		column_count = 3
	var row_count := ceili(float(visible_buffs.size()) / float(column_count))
	var gap := maxf(1.0, _cell_size * 0.035)
	var available_rect := base_rect.grow(-maxf(2.0, _cell_size * 0.08))
	var icon_size := minf(
		(available_rect.size.x - gap * float(column_count - 1)) / float(column_count),
		(available_rect.size.y - gap * float(row_count - 1)) / float(row_count)
	)
	icon_size = minf(icon_size, maxf(10.0, _cell_size * 0.46))
	for index in range(visible_buffs.size()):
		var column := index % column_count
		var row := index / column_count
		var icon_rect := Rect2(
			available_rect.position + Vector2(
				float(column) * (icon_size + gap),
				float(row) * (icon_size + gap)
			),
			Vector2.ONE * icon_size
		)
		var buff := visible_buffs[index]
		TileBuffIconRenderer.draw_icon(
			self,
			icon_rect,
			buff.buff_id,
			buff.buff_type,
			_get_tile_buff_draw_alpha(buff.buff_id)
		)


func _get_tile_buff_draw_alpha(buff_id: StringName) -> float:
	if _active_tile_buff_id.is_empty() or buff_id == _active_tile_buff_id:
		return 1.0
	return 0.18


func _draw_tile_buff_brush_preview() -> void:
	if not _tile_buffs_visible \
		or not _tile_buff_editing_active or _tile_buff_selection_mode \
		or _active_tile_buff_id.is_empty() \
		or _hovered_position == Vector2i(-1, -1) \
		or _tile_buff_visual_catalog == null:
		return
	var preview_rect := Rect2(
		Vector2(_hovered_position) * _cell_size,
		Vector2.ONE * _cell_size
	).grow(-4.0)
	var existing_set := _document.get_tile_buff_set_at(_hovered_position)
	var removes_existing := false
	if existing_set != null:
		for buff in existing_set.buffs:
			if buff.buff_id == _active_tile_buff_id:
				removes_existing = true
				break
	var previews_removal := _tile_buff_stroke_removes \
		if _tile_buff_stroke_active else _tile_buff_remove_modifier_active
	if previews_removal:
		draw_rect(preview_rect, Color(0.95, 0.25, 0.22, 0.24), true)
		draw_rect(preview_rect, Color(1.0, 0.38, 0.34, 0.92), false, 3.0)
		if removes_existing:
			draw_line(preview_rect.position, preview_rect.end, Color(1.0, 0.5, 0.46, 0.9), 3.0, true)
			draw_line(
				Vector2(preview_rect.end.x, preview_rect.position.y),
				Vector2(preview_rect.position.x, preview_rect.end.y),
				Color(1.0, 0.5, 0.46, 0.9),
				3.0,
				true
			)
		return
	var definition := _get_active_tile_buff_visual_definition()
	if definition == null:
		return
	draw_rect(preview_rect, Color(0.25, 0.78, 0.92, 0.16), true)
	TileBuffPatternRenderer.draw_pattern(self, preview_rect, definition, 0.4)
	var icon_size := minf(preview_rect.size.x, preview_rect.size.y) * 0.52
	TileBuffIconRenderer.draw_icon(
		self,
		Rect2(
			preview_rect.get_center() - Vector2.ONE * icon_size * 0.5,
			Vector2.ONE * icon_size
		),
		definition.buff_id,
		definition.buff_type,
		0.82
	)


func _get_active_tile_buff_visual_definition() -> TileBuffVisualDefinition:
	var definition := _tile_buff_visual_catalog.get_definition(_active_tile_buff_id)
	if definition != null:
		return definition
	var buff_type := DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
	var authored := TileBuffAuthoringDefinition.from_buff_id(_active_tile_buff_id)
	if authored != null:
		buff_type = authored.buff_type
	return _tile_buff_visual_catalog.get_definition_or_fallback(
		_active_tile_buff_id,
		buff_type
	)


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
		_set_tile_buff_remove_modifier_active(motion_event.ctrl_pressed)
		mouse_default_cursor_shape = _resolve_modifier_cursor_shape(
			motion_event.alt_pressed,
			motion_event.shift_pressed,
			motion_event.ctrl_pressed
		)
		var next_hovered := _get_placement_grid_position(motion_event.position)
		_hovered_position = next_hovered if _is_in_grid(next_hovered) else Vector2i(-1, -1)
		_hovered_subcell_position = _get_subcell_position(motion_event.position) \
			if _hovered_position != Vector2i(-1, -1) else Vector2i(-1, -1)
		_hovered_cursor_position = motion_event.position
		_hovered_room_anchor = _get_centered_room_anchor(
			motion_event.position,
			_preview_room_capacity
		)
		if _tile_buff_editing_active and _tile_buff_stroke_active \
			and motion_event.button_mask & MOUSE_BUTTON_MASK_LEFT \
			and _hovered_position != Vector2i(-1, -1):
			_emit_tile_buff_stroke_segment(
				_tile_buff_stroke_last_position,
				_hovered_position
			)
			_tile_buff_stroke_last_position = _hovered_position
		queue_redraw()
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		_set_tile_buff_remove_modifier_active(mouse_event.ctrl_pressed)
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
		if _tile_buff_editing_active and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			var buff_grid_position := _get_placement_grid_position(mouse_event.position)
			if _tile_buff_selection_mode:
				if mouse_event.pressed and _is_in_grid(buff_grid_position):
					tile_buff_cell_selected.emit(buff_grid_position)
				accept_event()
				return
			if mouse_event.pressed and _is_in_grid(buff_grid_position):
				_tile_buff_stroke_active = true
				_tile_buff_stroke_removes = mouse_event.ctrl_pressed
				_tile_buff_stroke_last_position = buff_grid_position
				tile_buff_stroke_started.emit(
					buff_grid_position,
					_tile_buff_stroke_removes
				)
			elif not mouse_event.pressed and _tile_buff_stroke_active:
				_tile_buff_stroke_active = false
				_tile_buff_stroke_removes = false
				_tile_buff_stroke_last_position = Vector2i(-1, -1)
				tile_buff_stroke_ended.emit()
			accept_event()
			return
		if mouse_event.pressed and mouse_event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var grid_position := _get_placement_grid_position(mouse_event.position)
			var subcell_position := _get_subcell_position(mouse_event.position)
			if _tile_buff_editing_active:
				accept_event()
				return
			var room_anchor := _get_centered_room_anchor(
				mouse_event.position,
				_preview_room_capacity
			)
			var room_grid_position := Vector2i(
				room_anchor / RoomFootprint.SUBCELLS_PER_MAP_CELL
			)
			if _is_in_grid(grid_position):
				if mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and (_preview_node_eraser or mouse_event.ctrl_pressed):
					var eraser_target := _get_node_eraser_target(
						grid_position,
						subcell_position
					)
					if eraser_target != null:
						node_erase_requested.emit(eraser_target.id)
					accept_event()
					return
				if mouse_event.button_index == MOUSE_BUTTON_RIGHT \
					and _try_request_room_passage_removal(mouse_event.position):
					accept_event()
					return
				if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
					if not _room_connection_room_id.is_empty() \
						or _marker_direction_selection_position != Vector2i(-1, -1):
						cell_pressed.emit(grid_position, subcell_position, true)
					accept_event()
					return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.alt_pressed:
					var interaction_position := _get_interaction_grid_position(mouse_event.position)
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
					var interaction_marker := _document.get_path_marker_at(
						interaction_position
					)
					if (
						_document.get_room_node_at(interaction_position) != null
						or (
							interaction_marker != null
							and DungeonMapGraphNodeKind.is_objective_room(
								interaction_marker.kind
							)
						)
					):
						cell_pressed.emit(interaction_position, subcell_position, false)
						accept_event()
						return
				if mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and not _preview_path_eraser \
					and _preview_kind == DungeonMapGraphNodeKind.Value.ROOM \
					and not _can_place_room_at(
						room_anchor,
						_preview_room_capacity,
						[room_grid_position]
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
				if mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and not _preview_path_eraser \
					and (DungeonMapGraphNodeKind.is_path_marker(_preview_kind) \
						or DungeonMapGraphNodeKind.is_objective_room(_preview_kind)) \
					and not _can_place_path_marker_at(_preview_kind, grid_position):
					return
				var is_room_placement := mouse_event.button_index == MOUSE_BUTTON_LEFT \
					and not _preview_path_eraser \
					and _preview_kind == DungeonMapGraphNodeKind.Value.ROOM
				cell_pressed.emit(
					room_grid_position if is_room_placement else grid_position,
					room_anchor if is_room_placement else subcell_position,
					false
				)
				accept_event()


func _emit_tile_buff_stroke_segment(from: Vector2i, to: Vector2i) -> void:
	if from == Vector2i(-1, -1) or from == to:
		return
	var delta := to - from
	var steps := maxi(absi(delta.x), absi(delta.y))
	for step in range(1, steps + 1):
		var progress := float(step) / float(steps)
		var position := Vector2i(Vector2(from).lerp(Vector2(to), progress).round())
		if _is_in_grid(position):
			tile_buff_stroke_extended.emit(position)


func _update_modifier_cursor() -> void:
	_set_tile_buff_remove_modifier_active(Input.is_key_pressed(KEY_CTRL))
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
	if _tile_buff_editing_active:
		if _tile_buff_selection_mode:
			return Control.CURSOR_ARROW
		return Control.CURSOR_CROSS if ctrl_pressed else Control.CURSOR_POINTING_HAND
	if alt_pressed:
		return Control.CURSOR_ARROW
	if ctrl_pressed:
		return Control.CURSOR_CROSS
	return Control.CURSOR_ARROW


func _set_tile_buff_remove_modifier_active(active: bool) -> void:
	if _tile_buff_remove_modifier_active == active:
		return
	_tile_buff_remove_modifier_active = active
	if _tile_buff_editing_active:
		queue_redraw()


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if _tile_buff_editing_active:
		return false
	var grid_position := Vector2i(at_position / _cell_size)
	if data is RoomTilePayload:
		var room_capacity := (data as RoomTilePayload).get_capacity()
		var room_anchor := _get_centered_room_anchor(at_position, room_capacity)
		var room_grid_position := Vector2i(
			room_anchor / RoomFootprint.SUBCELLS_PER_MAP_CELL
		)
		return _is_in_grid(grid_position) and _can_place_room_at(
			room_anchor,
			room_capacity,
			[room_grid_position]
		)
	if data is MapNodeKindPayload:
		var node_kind := (data as MapNodeKindPayload).get_kind()
		return _is_in_grid(grid_position) \
			and _can_place_path_marker_at(node_kind, grid_position) \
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
	if not _can_drop_data(at_position, data):
		return
	if data is RoomTilePayload:
		var room_capacity := (data as RoomTilePayload).get_capacity()
		var room_anchor := _get_centered_room_anchor(at_position, room_capacity)
		room_dropped.emit(
			Vector2i(room_anchor / RoomFootprint.SUBCELLS_PER_MAP_CELL),
			room_anchor,
			room_capacity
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


## The selected theme is authored metadata; the editor intentionally stays schematic.
func set_visual_theme(_theme: DungeonVisualThemeDefinition) -> void:
	queue_redraw()


func set_tile_buff_editing_active(active: bool) -> void:
	if not active and _tile_buff_stroke_active:
		_tile_buff_stroke_active = false
		_tile_buff_stroke_removes = false
		_tile_buff_stroke_last_position = Vector2i(-1, -1)
		tile_buff_stroke_ended.emit()
	_tile_buff_editing_active = active
	if active:
		clear_hover_preview()
	_update_modifier_cursor()
	queue_redraw()


func set_selected_tile_buff_position(grid_position: Vector2i) -> void:
	_selected_tile_buff_position = grid_position
	queue_redraw()


func set_tile_buff_visual_catalog(catalog: PrototypeTileBuffVisualCatalog) -> void:
	_tile_buff_visual_catalog = catalog
	queue_redraw()


func set_hidden_tile_buff_ids(buff_ids: Array[StringName]) -> void:
	_hidden_tile_buff_ids = buff_ids.duplicate()
	queue_redraw()


func set_tile_buffs_visible(visible_on_map: bool) -> void:
	_tile_buffs_visible = visible_on_map
	queue_redraw()


func set_active_tile_buff_id(buff_id: StringName) -> void:
	_active_tile_buff_id = buff_id
	queue_redraw()


func set_tile_buff_selection_mode(active: bool) -> void:
	_tile_buff_selection_mode = active
	if active and _tile_buff_stroke_active:
		_tile_buff_stroke_active = false
		_tile_buff_stroke_removes = false
		_tile_buff_stroke_last_position = Vector2i(-1, -1)
		tile_buff_stroke_ended.emit()
	_update_modifier_cursor()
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
	_node_deletion_planner = MapNodeDeletionPlanner.new(path_piece_catalog) \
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
	_room_passage_limit_policy = RoomPassageLimitPolicy.new(path_piece_catalog) \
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
	_hovered_room_anchor = _get_centered_room_anchor(get_local_mouse_position(), room_capacity)
	_preview_node_eraser = false
	_preview_path_eraser = false
	_preview_visible = true
	queue_redraw()


func set_path_eraser_preview() -> void:
	_preview_node_eraser = false
	_preview_path_eraser = true
	_preview_visible = true
	queue_redraw()



func set_node_eraser_preview() -> void:
	_preview_node_eraser = true
	_preview_path_eraser = false
	_preview_visible = true
	queue_redraw()


func clear_hover_preview() -> void:
	_preview_node_eraser = false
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


func clear_selection() -> void:
	_selected_positions.clear()
	queue_redraw()


func set_temporary_selection_active(active: bool) -> void:
	_temporary_selection_active = active


func refresh_selection() -> void:
	_remove_missing_selections()
	queue_redraw()


func _draw_node(node: DungeonMapGraphNodeDocument) -> void:
	var cell_origin := Vector2(node.grid_position) * _cell_size
	var cell_rect := Rect2(cell_origin, Vector2.ONE * _cell_size)
	var center := cell_rect.get_center()
	if node.kind == DungeonMapGraphNodeKind.Value.FACILITY:
		var is_active := _facility_path_connection_policy != null \
			and _facility_path_connection_policy.is_active(_document, node.grid_position)
		var facility_color := Color("8b6fc2") if is_active else Color("756b58")
		var marker_color := Color.WHITE if is_active else Color("d9b46c")
		var facility_rect := cell_rect.grow(-5.0)
		draw_rect(facility_rect, facility_color, true)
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
	if _preview_node_eraser:
		_draw_node_eraser_preview()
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
		var room_preview_document := create_room_placement_preview_document(
			_hovered_room_anchor,
			_preview_room_capacity
		)
		var can_place := room_preview_document != null
		if can_place:
			_draw_path_document_delta(
				room_preview_document,
				true,
				Vector2i(-1, -1)
			)
			_draw_room_placement_connection_previews(room_preview_document)
		var room_rect := _get_room_rect(
			Vector2i(_hovered_room_anchor / RoomFootprint.SUBCELLS_PER_MAP_CELL),
			_preview_room_capacity,
			_hovered_room_anchor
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
	if DungeonMapGraphNodeKind.is_path_marker(_preview_kind) \
		or DungeonMapGraphNodeKind.is_objective_room(_preview_kind):
		_draw_path_marker_preview(center, _preview_kind)


func _draw_path_marker_preview(
	center: Vector2,
	kind: DungeonMapGraphNodeKind.Value
) -> void:
	match kind:
		DungeonMapGraphNodeKind.Value.ENTRANCE:
			var color := Color(0.36, 0.65, 0.85, 0.78) \
				if _can_place_path_marker_at(kind, _hovered_position) \
				else Color(0.95, 0.3, 0.27, 0.78)
			_draw_marker(center, "E", color)
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			_draw_objective_room_preview(
				kind,
				_can_place_path_marker_at(kind, _hovered_position)
			)
		DungeonMapGraphNodeKind.Value.NEST:
			_draw_objective_room_preview(
				kind,
				_can_place_path_marker_at(kind, _hovered_position)
			)


func _draw_objective_room_preview(
	kind: DungeonMapGraphNodeKind.Value,
	can_place: bool
) -> void:
	if can_place:
		var preview_document := create_objective_room_placement_preview_document(
			_hovered_position,
			kind
		)
		if preview_document != null:
			_draw_path_document_delta(preview_document, true, Vector2i(-1, -1))
			_draw_room_placement_connection_previews(preview_document)
	var room_rect := _get_objective_room_rect(_hovered_position)
	var fill_color := (
		Color(0.44, 0.25, 0.24, 0.68)
		if kind == DungeonMapGraphNodeKind.Value.HERO_GUARD
		else Color(0.42, 0.34, 0.19, 0.68)
	)
	var border_color := (
		Color(0.94, 0.54, 0.47, 0.9)
		if kind == DungeonMapGraphNodeKind.Value.HERO_GUARD
		else Color(0.95, 0.78, 0.43, 0.9)
	)
	if not can_place:
		fill_color = Color(0.78, 0.22, 0.2, 0.62)
		border_color = Color(0.95, 0.4, 0.36, 0.9)
	draw_rect(room_rect, fill_color, true)
	draw_rect(room_rect, border_color, false, 3.0)
	MapObjectiveRoomIconRenderer.draw_icon(
		self,
		room_rect.get_center(),
		minf(room_rect.size.x, room_rect.size.y) * 0.34,
		kind,
		0.84
	)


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


func _draw_node_eraser_preview() -> void:
	var target := _get_node_eraser_target(_hovered_position, _hovered_subcell_position)
	_draw_eraser_icon(_hovered_cursor_position, 0.9 if target != null else 0.38)
	if target == null or _node_deletion_planner == null:
		return
	var preview_document := _node_deletion_planner.create_document(_document, target.id)
	if preview_document == null:
		return
	_draw_path_document_delta(preview_document, true, Vector2i(-1, -1))
	_draw_deleted_node_preview(target)


func _draw_deleted_node_preview(node: DungeonMapGraphNodeDocument) -> void:
	var red := Color(0.95, 0.27, 0.24, 0.58)
	if DungeonMapGraphNodeKind.is_path_node(node.kind):
		return
	if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
		var room_rect := _get_room_rect(
			node.grid_position,
			node.room_capacity,
			node.room_subcell_position
		)
		draw_rect(room_rect, red, true)
		draw_rect(room_rect, Color(1.0, 0.42, 0.38, 0.9), false, 3.0)
		_draw_capacity(room_rect.get_center(), node.room_capacity, Color(1.0, 0.9, 0.84, 0.9))
		return
	if DungeonMapGraphNodeKind.is_objective_room(node.kind):
		var objective_rect := _get_objective_room_rect(node.grid_position)
		draw_rect(objective_rect, red, true)
		draw_rect(objective_rect, Color(1.0, 0.42, 0.38, 0.9), false, 3.0)
		MapObjectiveRoomIconRenderer.draw_icon(
			self,
			objective_rect.get_center(),
			minf(objective_rect.size.x, objective_rect.size.y) * 0.34,
			node.kind,
			0.9
		)
		return
	var center := (Vector2(node.grid_position) + Vector2.ONE * 0.5) * _cell_size
	if node.kind == DungeonMapGraphNodeKind.Value.FACILITY:
		var rect := Rect2(
			Vector2(node.grid_position) * _cell_size,
			Vector2.ONE * _cell_size
		)
		draw_rect(rect.grow(-4.0), red, true)
		_draw_marker(center, "F", Color(1.0, 0.9, 0.84, 0.9))
		return
	if DungeonMapGraphNodeKind.is_path_marker(node.kind) \
		and not _path_marker_connection_policy.is_marker_over_path(_document, node) \
		and PathDirection.is_valid(node.marker_connection_direction):
		var connection_end := center \
			+ Vector2(PathDirection.get_offset(node.marker_connection_direction)) \
			* (_cell_size * 0.5)
		draw_line(
			center,
			connection_end,
			red,
			maxf(7.0, _cell_size * 0.28),
			true
		)
	match node.kind:
		DungeonMapGraphNodeKind.Value.ENTRANCE:
			_draw_marker(center, "E", red)
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			_draw_marker(center, "H", red)
		DungeonMapGraphNodeKind.Value.NEST:
			_draw_marker(center, "N", red)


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
	_draw_path_document_delta(preview_document, is_clear, _hovered_position)


func _draw_path_document_delta(
	preview_document: DungeonMapGraphDocument,
	is_clear: bool,
	highlighted_position: Vector2i
) -> void:
	_draw_removed_room_path_connection_previews(preview_document)
	_draw_added_room_path_connection_previews(preview_document, is_clear)

	var positions: Array[Vector2i] = []
	for node in _document.nodes + preview_document.nodes:
		if DungeonMapGraphNodeKind.is_path_node(node.kind) and node.grid_position not in positions:
			positions.append(node.grid_position)
	for position in positions:
		var current := _document.get_path_node_at(position)
		var changed := preview_document.get_path_node_at(position)
		if _path_nodes_match(current, changed):
			if position == highlighted_position and changed != null:
				_draw_path_preview_node(
					changed,
					Color(0.35, 0.82, 0.95, 0.62) if is_clear \
					else Color(0.95, 0.27, 0.24, 0.62)
				)
			continue
		if changed == null:
			_draw_path_preview_node(current, Color(0.95, 0.27, 0.24, 0.5))
		else:
			_draw_removed_path_arms(current, changed)
			var preview_color := (
				Color(0.35, 0.82, 0.95, 0.72) \
				if position == highlighted_position else Color(0.35, 0.82, 0.95, 0.52)
			) if is_clear else Color(0.95, 0.27, 0.24, 0.62)
			_draw_path_preview_node(changed, preview_color)


func _draw_room_placement_connection_previews(
	preview_document: DungeonMapGraphDocument
) -> void:
	if _room_path_connection_policy == null or _room_adjacency_policy == null:
		return
	var preview_room := preview_document.get_node_by_id(ROOM_PLACEMENT_PREVIEW_ID)
	if preview_room == null:
		return
	var preview_color := Color(0.35, 0.82, 0.95, 0.68)
	for connection in preview_room.room_entrance_connections:
		if not _room_path_connection_policy.is_connection_valid(
			preview_document,
			preview_room,
			connection
		):
			continue
		_draw_room_connection(
			_room_path_connection_policy.get_authored_port_point(
				preview_room,
				connection
			),
			_room_path_connection_policy.get_authored_connection_point(
				preview_room,
				connection
			),
			preview_color
		)
	for adjacency in _room_adjacency_policy.get_connections(preview_document):
		if adjacency.first_room_id != ROOM_PLACEMENT_PREVIEW_ID \
			and adjacency.second_room_id != ROOM_PLACEMENT_PREVIEW_ID:
			continue
		var first_room := preview_document.get_node_by_id(adjacency.first_room_id)
		var second_room := preview_document.get_node_by_id(adjacency.second_room_id)
		_draw_room_connection(
			_room_path_connection_policy.get_port_point(
				first_room,
				adjacency.first_port_direction
			),
			_room_path_connection_policy.get_port_point(
				second_room,
				adjacency.second_port_direction
			),
			preview_color
		)


func _draw_removed_room_path_connection_previews(
	preview_document: DungeonMapGraphDocument
) -> void:
	if _room_path_connection_policy == null:
		return
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	var path_width := maxf(5.0, _cell_size * 0.22)
	for current_room in _document.nodes:
		if not DungeonMapGraphNodeKind.is_room_node(current_room.kind):
			continue
		var preview_room := preview_document.get_node_by_id(current_room.id)
		if preview_room == null:
			continue
		for current_connection in current_room.room_entrance_connections:
			if _room_has_matching_connection(preview_room, current_connection):
				continue
			var start := _room_path_connection_policy.get_authored_port_point(
				current_room,
				current_connection
			) * subcell_size
			var end := _room_path_connection_policy.get_authored_connection_point(
				current_room,
				current_connection
			) * subcell_size
			draw_line(start, end, Color(0.16, 0.14, 0.11, 0.94), path_width + 4.0, true)
			draw_line(start, end, Color(0.95, 0.3, 0.27, 0.78), 2.0, true)


func _draw_added_room_path_connection_previews(
	preview_document: DungeonMapGraphDocument,
	is_clear: bool
) -> void:
	if _room_path_connection_policy == null:
		return
	var preview_color := Color(0.35, 0.82, 0.95, 0.72) \
		if is_clear else Color(0.95, 0.27, 0.24, 0.68)
	for preview_room in preview_document.nodes:
		if not DungeonMapGraphNodeKind.is_room_node(preview_room.kind) \
			or not RoomFootprint.is_valid_capacity(preview_room.room_capacity):
			continue
		var current_room := _document.get_node_by_id(preview_room.id)
		if current_room == null:
			continue
		for preview_connection in preview_room.room_entrance_connections:
			if _room_has_matching_connection(current_room, preview_connection) \
				or not _room_path_connection_policy.is_connection_valid(
					preview_document,
					preview_room,
					preview_connection
				):
				continue
			_draw_room_connection(
				_room_path_connection_policy.get_authored_port_point(
					preview_room,
					preview_connection
				),
				_room_path_connection_policy.get_authored_connection_point(
					preview_room,
					preview_connection
				),
				preview_color
			)


func _room_has_matching_connection(
	room: DungeonMapGraphNodeDocument,
	expected: RoomEntranceConnectionDocument
) -> bool:
	for connection in room.room_entrance_connections:
		if connection.port_direction == expected.port_direction \
			and connection.path_node_id == expected.path_node_id \
			and connection.port_subcell_position == expected.port_subcell_position:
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


func create_room_placement_preview_document(
	room_anchor: Vector2i,
	room_capacity: int
) -> DungeonMapGraphDocument:
	if _document == null or _room_placement_planner == null:
		return null
	return _room_placement_planner.create_document(
		_document,
		Vector2i(room_anchor / RoomFootprint.SUBCELLS_PER_MAP_CELL),
		room_anchor,
		room_capacity,
		ROOM_PLACEMENT_PREVIEW_ID
	)


func create_objective_room_placement_preview_document(
	grid_position: Vector2i,
	kind: DungeonMapGraphNodeKind.Value
) -> DungeonMapGraphDocument:
	if _document == null or _room_placement_planner == null \
		or not DungeonMapGraphNodeKind.is_objective_room(kind) \
		or _document.get_node_by_kind(kind) != null:
		return null
	if _objective_room_placement_policy == null \
		or not _objective_room_placement_policy.can_place(
			_document,
			grid_position
		):
		return null
	return _room_placement_planner.create_document(
		_document,
		grid_position,
		DungeonObjectiveRoomFootprint.get_anchor_subcell(grid_position),
		DungeonObjectiveRoomFootprint.CAPACITY,
		ROOM_PLACEMENT_PREVIEW_ID,
		kind
	)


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
		if not DungeonMapGraphNodeKind.is_room_node(room.kind):
			continue
		for connection in room.room_entrance_connections:
			if not _room_path_connection_policy.is_connection_valid(
				_document,
				room,
				connection
			):
				continue
			_draw_themed_room_connection(
				_room_path_connection_policy.get_authored_port_point(room, connection),
				_room_path_connection_policy.get_authored_connection_point(room, connection)
			)


func _draw_room_adjacency_connections() -> void:
	if _room_adjacency_policy == null or _room_path_connection_policy == null:
		return
	for connection in _room_adjacency_policy.get_connections(_document):
		var first_room := _document.get_node_by_id(connection.first_room_id)
		var second_room := _document.get_node_by_id(connection.second_room_id)
		if first_room == null or second_room == null:
			continue
		_draw_themed_room_connection(
			_room_path_connection_policy.get_port_point(
				first_room,
				connection.first_port_direction
			),
			_room_path_connection_policy.get_port_point(
				second_room,
				connection.second_port_direction
			)
		)


func _draw_themed_room_connection(port_point: Vector2, path_point: Vector2) -> void:
	_draw_room_connection(port_point, path_point, PATH_COLOR)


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
		if not DungeonMapGraphNodeKind.is_room_node(room.kind):
			continue
		for connection in room.room_entrance_connections:
			if not _room_path_connection_policy.is_connection_valid(
				_document,
				room,
				connection
			):
				continue
			var passage_start := _room_path_connection_policy.get_authored_port_point(
				room,
				connection
			) * subcell_size
			var passage_end := _room_path_connection_policy.get_authored_connection_point(
				room,
				connection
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
	if room == null or not DungeonMapGraphNodeKind.is_room_node(room.kind):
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
	if room == null or not DungeonMapGraphNodeKind.is_room_node(room.kind):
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
	if room == null or not DungeonMapGraphNodeKind.is_room_node(room.kind):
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
		if node.kind == DungeonMapGraphNodeKind.Value.ENTRANCE \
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
				_draw_objective_room(node, Color("6f3f3d"), Color("ef8a78"))
			DungeonMapGraphNodeKind.Value.NEST:
				_draw_objective_room(node, Color("6b5730"), Color("f2c66d"))


func _draw_objective_room(
	node: DungeonMapGraphNodeDocument,
	fill_color: Color,
	border_color: Color
) -> void:
	var room_rect := _get_objective_room_rect(node.grid_position)
	draw_rect(room_rect, fill_color, true)
	draw_rect(room_rect, border_color, false, 2.0)
	MapObjectiveRoomIconRenderer.draw_icon(
		self,
		room_rect.get_center(),
		minf(room_rect.size.x, room_rect.size.y) * 0.34,
		node.kind
	)
	if PathDirection.is_valid(node.marker_connection_direction):
		var port_center := (
			room_rect.get_center()
			+ Vector2(PathDirection.get_offset(node.marker_connection_direction))
			* room_rect.size.x * 0.5
		)
		draw_circle(port_center, maxf(3.5, _cell_size * 0.1), PATH_COLOR)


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


func _can_place_path_marker_at(
	kind: DungeonMapGraphNodeKind.Value,
	grid_position: Vector2i
) -> bool:
	if _document == null:
		return false
	if kind == DungeonMapGraphNodeKind.Value.ENTRANCE:
		return ENTRANCE_BOUNDARY_POLICY.is_on_boundary(grid_position, _document.grid_size)
	if DungeonMapGraphNodeKind.is_objective_room(kind):
		return create_objective_room_placement_preview_document(
			grid_position,
			kind
		) != null
	return true


func _can_place_path_at(grid_position: Vector2i) -> bool:
	var preview := create_path_change_preview_document(
		grid_position,
		_preview_kind,
		_preview_piece_id
	)
	return preview != null \
		and _room_placement_clearance_policy != null \
		and _room_placement_clearance_policy.are_all_rooms_clear(preview) \
		and _room_passage_limit_policy != null \
		and _room_passage_limit_policy.are_all_rooms_within_limit(preview)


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
		return create_room_placement_preview_document(room_anchor, room_capacity) != null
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
			if (
				DungeonMapGraphNodeKind.is_objective_room(node.kind)
				and _get_objective_room_rect(node.grid_position).has_point(local_position)
			):
				return node.grid_position
	return Vector2i(local_position / _cell_size)


func _get_placement_grid_position(local_position: Vector2) -> Vector2i:
	return Vector2i(local_position / _cell_size)


func _get_subcell_position(local_position: Vector2) -> Vector2i:
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	return Vector2i(local_position / subcell_size)


func _get_centered_room_anchor(local_position: Vector2, room_capacity: int) -> Vector2i:
	if room_capacity not in PackedInt32Array([1, 3, 5]):
		return _get_subcell_position(local_position)
	var subcell_size := _cell_size / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
	var center_subcell := Vector2i(
		roundi(local_position.x / subcell_size),
		roundi(local_position.y / subcell_size)
	)
	var half_side := RoomFootprint.get_side_in_subcells(room_capacity) / 2
	return center_subcell - Vector2i.ONE * half_side


func create_node_deletion_preview_document(
	node_id: StringName
) -> DungeonMapGraphDocument:
	if _node_deletion_planner == null:
		return null
	return _node_deletion_planner.create_document(_document, node_id)


func _get_node_eraser_target(
	grid_position: Vector2i,
	subcell_position: Vector2i
) -> DungeonMapGraphNodeDocument:
	if _document == null or not _is_in_grid(grid_position):
		return null
	for index in range(_document.nodes.size() - 1, -1, -1):
		var room := _document.nodes[index]
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		var room_anchor := RoomFootprint.resolve_anchor_subcell(
			room.grid_position,
			room.room_subcell_position
		)
		if RoomFootprint.get_subcell_rect(room_anchor, room.room_capacity).has_point(
			subcell_position
		):
			return room
	for index in range(_document.nodes.size() - 1, -1, -1):
		var objective := _document.nodes[index]
		if (
			DungeonMapGraphNodeKind.is_objective_room(objective.kind)
			and DungeonObjectiveRoomFootprint.get_subcell_rect(
				objective.grid_position
			).has_point(subcell_position)
		):
			return objective
	# Terminal overlays are erased before any path beneath their authored center.
	for index in range(_document.nodes.size() - 1, -1, -1):
		var marker := _document.nodes[index]
		if marker.grid_position == grid_position \
			and DungeonMapGraphNodeKind.is_path_marker(marker.kind):
			return marker
	var path_node: DungeonMapGraphNodeDocument = null
	for index in range(_document.nodes.size() - 1, -1, -1):
		var node := _document.nodes[index]
		if node.grid_position != grid_position:
			continue
		if DungeonMapGraphNodeKind.is_path_node(node.kind):
			path_node = node
		else:
			return node
	return path_node


func _get_objective_room_rect(marker_position: Vector2i) -> Rect2:
	var map_rect := DungeonObjectiveRoomFootprint.get_map_rect(marker_position)
	return Rect2(
		map_rect.position * _cell_size,
		map_rect.size * _cell_size
	)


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
	_hovered_room_anchor = Vector2i(-1, -1)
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
