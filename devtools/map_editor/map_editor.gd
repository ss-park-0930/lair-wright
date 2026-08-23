extends Control

enum PaletteTool {
	NODE,
	PATH_ERASER,
	SELECTION,
}

const MAX_UNDO_HISTORY := 100
const SHORTCUT_FONT_SIZE := 10
const SHORTCUT_SCROLL_HEIGHT := 120.0
const PALETTE_CONTENT_WIDTH := 232.0

var _path_piece_catalog: PathPieceCatalog
var _graph_builder: DungeonMapGraphBuilder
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
var _document: DungeonMapGraphDocument
var _canvas: MapEditorCanvas
var _canvas_scroll: ScrollContainer
var _piece_buttons: Array[PathPiecePaletteButton] = []
var _selected_path_piece_id := PrototypePathPieceCatalog.HORIZONTAL_ID
var _room_buttons: Array[RoomPaletteButton] = []
var _node_kind_buttons: Array[NodeKindPaletteButton] = []
var _path_eraser_button: PathEraserPaletteButton
var _selection_button: SelectionPaletteButton
var _node_button_group: ButtonGroup
var _active_palette_tool := PaletteTool.NODE
var _selected_kind: DungeonMapGraphNodeKind.Value = DungeonMapGraphNodeKind.Value.PATH
var _selected_room_capacity := 3
var _has_palette_selection := true
var _map_id_edit: LineEdit
var _display_key_edit: LineEdit
var _unlock_cost_spin: SpinBox
var _random_start_check: CheckBox
var _modifier_ids_edit: LineEdit
var _validation_label: RichTextLabel
var _selection_label: Label
var _open_dialog: FileDialog
var _save_dialog: FileDialog
var _current_path := ""
var _undo_stack: Array[DungeonMapGraphDocument] = []
var _undo_button: Button
var _pending_marker_direction_position := Vector2i(-1, -1)
var _pending_marker_is_new := false
var _pending_room_connection_room_id: StringName = &""
var _pending_room_connection_port_direction := 0
var _pending_room_is_new := false
var _alt_selection_active := false
var _alt_selection_previous_status := ""


func _ready() -> void:
	_path_piece_catalog = PrototypePathPieceCatalog.new()
	_graph_builder = DungeonMapGraphBuilder.new(_path_piece_catalog)
	_path_piece_auto_connector = PathPieceAutoConnector.new(_path_piece_catalog)
	_dangling_path_eraser = DanglingPathEraser.new(_path_piece_catalog)
	_facility_path_connection_policy = FacilityPathConnectionPolicy.new(_path_piece_catalog)
	_path_marker_connection_policy = PathMarkerConnectionPolicy.new(_path_piece_catalog)
	_room_placement_clearance_policy = RoomPlacementClearancePolicy.new(_path_piece_catalog)
	_room_placement_planner = RoomPlacementPlanner.new(_path_piece_catalog)
	_room_path_connection_policy = RoomPathConnectionPolicy.new(_path_piece_catalog)
	_room_adjacency_policy = RoomAdjacencyPolicy.new(_path_piece_catalog)
	_room_path_bridge_policy = RoomPathBridgePolicy.new(_path_piece_catalog)
	_room_path_contact_policy = RoomPathContactPolicy.new(_path_piece_catalog)
	_build_ui()
	_on_path_piece_selected(_selected_path_piece_id)
	_set_document(_create_default_document())


func _process(_delta: float) -> void:
	_set_alt_selection_active(Input.is_key_pressed(KEY_ALT))


func get_document() -> DungeonMapGraphDocument:
	return _document


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.ctrl_pressed and key_event.keycode == KEY_Z:
			_on_undo_pressed()
			get_viewport().set_input_as_handled()
		elif key_event.pressed and not key_event.echo \
			and key_event.keycode in [KEY_DELETE, KEY_BACKSPACE]:
			_delete_selected_nodes()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var root_layout := VBoxContainer.new()
	root_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_layout)
	root_layout.add_child(_build_toolbar())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_layout.add_child(body)
	body.add_child(_build_palette())

	_canvas_scroll = ScrollContainer.new()
	_canvas_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas = MapEditorCanvas.new()
	_canvas.cell_pressed.connect(_on_canvas_cell_pressed)
	_canvas.path_piece_dropped.connect(_on_canvas_path_piece_dropped)
	_canvas.room_dropped.connect(_on_canvas_room_dropped)
	_canvas.node_kind_dropped.connect(_on_canvas_node_kind_dropped)
	_canvas.tiles_move_requested.connect(_on_canvas_tiles_move_requested)
	_canvas.room_port_selected.connect(_on_room_port_selected)
	_canvas.room_passage_remove_requested.connect(_on_room_passage_remove_requested)
	_canvas.room_pair_passage_remove_requested.connect(
		_on_room_pair_passage_remove_requested
	)
	_canvas.room_connection_target_selected.connect(_on_room_connection_target_selected)
	_canvas_scroll.add_child(_canvas)
	body.add_child(_canvas_scroll)
	body.add_child(_build_inspector())

	_open_dialog = FileDialog.new()
	_open_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_open_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_open_dialog.add_filter("*.tres", tr(&"DEV_MAP_EDITOR_FILTER"))
	_open_dialog.file_selected.connect(_on_file_opened)
	add_child(_open_dialog)

	_save_dialog = FileDialog.new()
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_save_dialog.add_filter("*.tres", tr(&"DEV_MAP_EDITOR_FILTER"))
	_save_dialog.file_selected.connect(_on_file_saved)
	add_child(_save_dialog)


func _build_toolbar() -> Control:
	var toolbar := HBoxContainer.new()
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_NEW", _on_new_pressed))
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_OPEN", _on_open_pressed))
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_SAVE", _on_save_pressed))
	_undo_button = _make_button(&"DEV_MAP_EDITOR_UNDO", _on_undo_pressed)
	_undo_button.disabled = true
	toolbar.add_child(_undo_button)
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_VALIDATE", _validate_document))
	var title := Label.new()
	title.text = tr(&"DEV_MAP_EDITOR_TITLE")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toolbar.add_child(title)
	return toolbar


func _build_palette() -> Control:
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 260.0
	panel.add_child(_make_heading(&"DEV_MAP_EDITOR_PALETTE"))
	var marker_legend := Label.new()
	marker_legend.text = tr(&"DEV_MAP_EDITOR_MARKER_LEGEND")
	marker_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	marker_legend.add_theme_font_size_override("font_size", 12)
	panel.add_child(marker_legend)

	panel.add_child(_make_label(&"DEV_MAP_EDITOR_NODE_LIST"))
	_node_button_group = ButtonGroup.new()
	_node_button_group.allow_unpress = true
	var palette_scroll := ScrollContainer.new()
	palette_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var palette_grid := GridContainer.new()
	palette_grid.columns = 4
	_selection_button = SelectionPaletteButton.new()
	_selection_button.custom_minimum_size = Vector2(56.0, 56.0)
	_selection_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_selection_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_selection_button.button_group = _node_button_group
	_selection_button.configure(tr(&"DEV_MAP_EDITOR_SELECTION_TOOL"))
	_selection_button.selection_tool_selected.connect(_on_selection_tool_selected)
	palette_grid.add_child(_selection_button)
	var special_kinds: Array[DungeonMapGraphNodeKind.Value] = [
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		DungeonMapGraphNodeKind.Value.NEST,
		DungeonMapGraphNodeKind.Value.FACILITY,
	]
	var special_keys: Array[StringName] = [
		&"DEV_MAP_EDITOR_KIND_ENTRANCE",
		&"DEV_MAP_EDITOR_KIND_HERO",
		&"DEV_MAP_EDITOR_KIND_NEST",
		&"DEV_MAP_EDITOR_KIND_FACILITY",
	]
	for index in range(special_kinds.size()):
		var node_kind_button := NodeKindPaletteButton.new()
		node_kind_button.custom_minimum_size = Vector2(56.0, 56.0)
		node_kind_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		node_kind_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		node_kind_button.button_group = _node_button_group
		node_kind_button.configure(special_kinds[index], tr(special_keys[index]))
		node_kind_button.node_kind_selected.connect(_on_special_node_selected)
		_node_kind_buttons.append(node_kind_button)
		palette_grid.add_child(node_kind_button)
	for capacity in PackedInt32Array([1, 3, 5]):
		var room_button := RoomPaletteButton.new()
		room_button.custom_minimum_size = Vector2(56.0, 56.0)
		room_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		room_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		room_button.button_group = _node_button_group
		var room_key := StringName("ROOM_TILE_%d" % capacity)
		room_button.configure(capacity, tr(room_key))
		room_button.room_selected.connect(_on_room_selected)
		_room_buttons.append(room_button)
		palette_grid.add_child(room_button)
	_path_eraser_button = PathEraserPaletteButton.new()
	_path_eraser_button.custom_minimum_size = Vector2(56.0, 56.0)
	_path_eraser_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_path_eraser_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_path_eraser_button.button_group = _node_button_group
	_path_eraser_button.configure(tr(&"DEV_MAP_EDITOR_PATH_ERASER"))
	_path_eraser_button.eraser_selected.connect(_on_path_eraser_selected)
	palette_grid.add_child(_path_eraser_button)
	for definition in _path_piece_catalog.get_palette_definitions():
		var piece_button := PathPiecePaletteButton.new()
		piece_button.custom_minimum_size = Vector2(56.0, 56.0)
		piece_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		piece_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		piece_button.button_group = _node_button_group
		piece_button.configure(definition, tr(definition.get_display_name_key()))
		piece_button.piece_selected.connect(_on_path_piece_selected)
		if definition.get_id() == _selected_path_piece_id:
			piece_button.button_pressed = true
		_piece_buttons.append(piece_button)
		palette_grid.add_child(piece_button)
	palette_scroll.add_child(palette_grid)
	panel.add_child(palette_scroll)

	panel.add_child(_make_heading(&"DEV_MAP_EDITOR_SHORTCUTS"))
	var shortcut_scroll := ScrollContainer.new()
	shortcut_scroll.name = "ShortcutScroll"
	shortcut_scroll.custom_minimum_size.y = SHORTCUT_SCROLL_HEIGHT
	shortcut_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shortcut_scroll.size_flags_vertical = Control.SIZE_SHRINK_END
	shortcut_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shortcut_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var hint := Label.new()
	hint.name = "ShortcutHint"
	hint.text = "%s\n%s\n%s" % [
		tr(&"DEV_MAP_EDITOR_HINT"),
		tr(&"DEV_MAP_EDITOR_ROOM_EDIT_PATH_DELETE_HINT"),
		tr(&"DEV_MAP_EDITOR_ROOM_PATH_AUTO_CONNECT_HINT"),
	]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = PALETTE_CONTENT_WIDTH
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size", SHORTCUT_FONT_SIZE)
	shortcut_scroll.add_child(hint)
	panel.add_child(shortcut_scroll)
	_selection_label = Label.new()
	_selection_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_selection_label)
	return panel


func _build_inspector() -> Control:
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = 270.0
	panel.add_child(_make_heading(&"DEV_MAP_EDITOR_PROPERTIES"))
	panel.add_child(_make_label(&"DEV_MAP_EDITOR_MAP_ID"))
	_map_id_edit = LineEdit.new()
	_map_id_edit.text_changed.connect(func(value: String) -> void: _document.map_id = StringName(value))
	panel.add_child(_map_id_edit)
	panel.add_child(_make_label(&"DEV_MAP_EDITOR_DISPLAY_KEY"))
	_display_key_edit = LineEdit.new()
	_display_key_edit.text_changed.connect(func(value: String) -> void: _document.display_name_key = StringName(value))
	panel.add_child(_display_key_edit)
	panel.add_child(_make_label(&"DEV_MAP_EDITOR_UNLOCK_COST"))
	_unlock_cost_spin = SpinBox.new()
	_unlock_cost_spin.max_value = 999.0
	_unlock_cost_spin.value_changed.connect(func(value: float) -> void: _document.unlock_point_cost = int(value))
	panel.add_child(_unlock_cost_spin)
	_random_start_check = CheckBox.new()
	_random_start_check.text = tr(&"DEV_MAP_EDITOR_RANDOM_START")
	_random_start_check.toggled.connect(func(value: bool) -> void: _document.allows_random_start = value)
	panel.add_child(_random_start_check)
	panel.add_child(_make_label(&"DEV_MAP_EDITOR_MODIFIERS"))
	_modifier_ids_edit = LineEdit.new()
	_modifier_ids_edit.placeholder_text = tr(&"DEV_MAP_EDITOR_MODIFIER_PLACEHOLDER")
	_modifier_ids_edit.text_changed.connect(_on_modifier_ids_changed)
	panel.add_child(_modifier_ids_edit)
	panel.add_child(_make_heading(&"DEV_MAP_EDITOR_VALIDATION"))
	_validation_label = RichTextLabel.new()
	_validation_label.bbcode_enabled = true
	_validation_label.fit_content = true
	_validation_label.custom_minimum_size.y = 190.0
	panel.add_child(_validation_label)
	return panel


func _set_document(document: DungeonMapGraphDocument, clear_undo_history: bool = true) -> void:
	_cancel_marker_direction_selection()
	_cancel_room_connection_selection(false)
	_document = document
	_room_path_bridge_policy.connect_rooms_to_paths(_document)
	if clear_undo_history:
		_undo_stack.clear()
		_update_undo_button()
	_graph_builder.rebuild_edges(_document)
	_canvas.set_path_piece_catalog(_path_piece_catalog)
	_canvas.set_document(_document)
	if clear_undo_history:
		_fit_canvas_to_available_width.call_deferred()
	_sync_hover_preview()
	_map_id_edit.text = String(_document.map_id)
	_display_key_edit.text = String(_document.display_name_key)
	_unlock_cost_spin.value = _document.unlock_point_cost
	_random_start_check.button_pressed = _document.allows_random_start
	_modifier_ids_edit.text = ", ".join(_document.modifier_ids)
	_validate_document()


func _create_default_document() -> DungeonMapGraphDocument:
	return PrototypeDungeonMapGraphFactory.new(_path_piece_catalog).create()


func _on_canvas_cell_pressed(
	grid_position: Vector2i,
	subcell_position: Vector2i,
	erase: bool
) -> void:
	if not _pending_room_connection_room_id.is_empty():
		if erase:
			var selected_path := _document.get_path_node_at(grid_position)
			if selected_path != null:
				_cancel_room_connection_selection(false)
				_delete_path_node(selected_path)
				return
			_cancel_pending_room_passage()
		else:
			var next_room := _find_room_at_subcell(subcell_position)
			if next_room != null and next_room.id != _pending_room_connection_room_id:
				_begin_room_connection_selection(next_room, false)
		return
	if _pending_marker_direction_position != Vector2i(-1, -1) and erase:
		_cancel_marker_direction_selection(true)
		return
	if erase:
		var marker := _document.get_path_marker_at(grid_position)
		if marker != null:
			var markers_to_delete: Array[DungeonMapGraphNodeDocument] = [marker]
			_delete_nodes(markers_to_delete)
			return
		var room := _find_room_at_subcell(subcell_position)
		if room != null:
			var rooms_to_delete: Array[DungeonMapGraphNodeDocument] = [room]
			_delete_nodes(rooms_to_delete)
			return
	if _pending_marker_direction_position != Vector2i(-1, -1):
		if erase:
			return
		_select_pending_marker_direction(grid_position)
		return
	if _is_selection_mode_active():
		var selectable_room := _find_room_at_subcell(subcell_position)
		if selectable_room != null:
			_begin_room_connection_selection(selectable_room, false)
			return
		var selectable_marker := _document.get_path_marker_at(grid_position)
		if selectable_marker != null:
			_begin_marker_direction_selection(selectable_marker.grid_position, false)
			return
		if not erase and _document.get_node_at(grid_position) != null:
			_canvas.set_selected_positions([grid_position])
		return
	if not erase:
		var clicked_room := _find_room_at_subcell(subcell_position)
		if clicked_room != null:
			_begin_room_connection_selection(clicked_room, false)
			return
	if not _has_palette_selection:
		return
	if _active_palette_tool == PaletteTool.PATH_ERASER:
		if not erase:
			_erase_dangling_path_at(grid_position)
		return
	_apply_canvas_edit(grid_position, erase, _selected_path_piece_id, subcell_position)


func _on_canvas_path_piece_dropped(grid_position: Vector2i, piece_id: StringName) -> void:
	_on_path_piece_selected(piece_id)
	_apply_canvas_edit(grid_position, false, piece_id, grid_position * RoomFootprint.SUBCELLS_PER_MAP_CELL)


func _on_canvas_room_dropped(
	grid_position: Vector2i,
	subcell_position: Vector2i,
	capacity: int
) -> void:
	_on_room_selected(capacity)
	_apply_canvas_edit(
		grid_position,
		false,
		&"",
		subcell_position
	)


func _on_canvas_node_kind_dropped(
	grid_position: Vector2i,
	kind: DungeonMapGraphNodeKind.Value
) -> void:
	_on_special_node_selected(kind)
	_apply_canvas_edit(
		grid_position,
		false,
		_selected_path_piece_id,
		grid_position * RoomFootprint.SUBCELLS_PER_MAP_CELL
	)


func _apply_canvas_edit(
	grid_position: Vector2i,
	erase: bool,
	piece_id: StringName,
	room_subcell_position: Vector2i = RoomFootprint.UNSET_SUBCELL_POSITION
) -> void:
	var selected_kind := _selected_kind
	var existing_node := _get_edit_target(grid_position, selected_kind)
	if erase and existing_node == null:
		return
	if erase and DungeonMapGraphNodeKind.is_path_node(existing_node.kind) \
		and _is_path_required_by_room(existing_node.id):
		return
	if not erase and selected_kind == DungeonMapGraphNodeKind.Value.FACILITY \
		and not _facility_path_connection_policy.can_place_at(_document, grid_position):
		return
	if not erase and DungeonMapGraphNodeKind.is_path_node(selected_kind) \
		and _document.get_facility_node_at(grid_position) != null:
		return
	if not erase and DungeonMapGraphNodeKind.is_path_node(selected_kind):
		var path_preview := _canvas.create_path_change_preview_document(
			grid_position,
			selected_kind,
			piece_id
		)
		if path_preview == null \
			or not _room_placement_clearance_policy.are_all_rooms_clear(path_preview):
			return
	if not erase and selected_kind == DungeonMapGraphNodeKind.Value.ROOM:
		room_subcell_position = RoomFootprint.resolve_anchor_subcell(
			grid_position,
			room_subcell_position
		)
		if existing_node != null and existing_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			var existing_room_anchor := RoomFootprint.resolve_anchor_subcell(
				existing_node.grid_position,
				existing_node.room_subcell_position
			)
			if existing_room_anchor != room_subcell_position:
				existing_node = null
		if existing_node != null and existing_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			_begin_room_connection_selection(existing_node, false)
			return
		var room_document := _create_room_placement_document(
			grid_position,
			room_subcell_position,
			_selected_room_capacity
		)
		if room_document == null:
			return
		_push_undo_snapshot()
		_set_document(room_document, false)
		_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED_ROOM") % _selected_room_capacity
		_sync_hover_preview()
		return
	_push_undo_snapshot()
	if erase:
		var removed_node := existing_node.duplicate_document()
		_document.remove_node(existing_node)
		_path_piece_auto_connector.disconnect_removed_piece(_document, removed_node)
	else:
		var replaced_node: DungeonMapGraphNodeDocument = null
		if existing_node != null:
			replaced_node = existing_node.duplicate_document()
		var node := existing_node
		if node == null:
			node = DungeonMapGraphNodeDocument.new()
			node.id = _create_unique_node_id(grid_position)
			node.grid_position = grid_position
			_document.nodes.append(node)
		node.kind = selected_kind
		node.path_piece_id = piece_id if DungeonMapGraphNodeKind.is_path_node(node.kind) else &""
		node.marker_connection_direction = 0
		node.room_capacity = _selected_room_capacity if node.kind == DungeonMapGraphNodeKind.Value.ROOM else 0
		node.room_subcell_position = room_subcell_position \
			if node.kind == DungeonMapGraphNodeKind.Value.ROOM \
			else RoomFootprint.UNSET_SUBCELL_POSITION
		if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			node.room_entrance_connections.clear()
		if replaced_node != null:
			_path_piece_auto_connector.disconnect_removed_piece(_document, replaced_node)
			if DungeonMapGraphNodeKind.is_path_marker(replaced_node.kind):
				_path_marker_connection_policy.disconnect_from_path(_document, replaced_node)
		if DungeonMapGraphNodeKind.is_path_node(selected_kind):
			_path_piece_auto_connector.connect_added_piece(_document, grid_position)
			_room_path_contact_policy.reconcile_path_room_contacts(
				_document,
				node,
				replaced_node.path_piece_id if replaced_node != null else &""
			)
			_room_path_bridge_policy.connect_rooms_to_paths(_document)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED") % [grid_position.x, grid_position.y]
	_graph_builder.rebuild_edges(_document)
	_canvas.refresh_selection()
	_validate_document()
	_canvas.queue_redraw()
	if not erase and DungeonMapGraphNodeKind.is_path_marker(selected_kind):
		_begin_marker_direction_selection(grid_position, true)


func _delete_selected_nodes() -> void:
	var nodes: Array[DungeonMapGraphNodeDocument] = []
	for position in _canvas.get_selected_positions():
		var node := _document.get_room_node_at(position)
		if node == null:
			node = _document.get_node_at(position)
		if node != null and node not in nodes:
			nodes.append(node)
	_delete_nodes(nodes)


func _delete_nodes(nodes: Array[DungeonMapGraphNodeDocument]) -> void:
	if nodes.is_empty():
		return
	var deleting_room_ids: Array[StringName] = []
	for node in nodes:
		if node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			deleting_room_ids.append(node.id)
	for node in nodes:
		if DungeonMapGraphNodeKind.is_path_node(node.kind) \
			and _is_path_required_by_room(node.id, deleting_room_ids):
			return
	_push_undo_snapshot()
	for node in nodes:
		var removed_node := node.duplicate_document()
		if DungeonMapGraphNodeKind.is_path_marker(removed_node.kind):
			_path_marker_connection_policy.disconnect_from_path(_document, removed_node)
		_document.remove_node(node)
		if DungeonMapGraphNodeKind.is_path_node(removed_node.kind):
			_path_piece_auto_connector.disconnect_removed_piece(_document, removed_node)
	for index in range(_document.room_passage_suppressions.size() - 1, -1, -1):
		var suppression := _document.room_passage_suppressions[index]
		if suppression.first_room_id in deleting_room_ids \
			or suppression.second_room_id in deleting_room_ids:
			_document.room_passage_suppressions.remove_at(index)
	_graph_builder.rebuild_edges(_document)
	_canvas.refresh_selection()
	_selection_label.text = tr(&"DEV_MAP_EDITOR_NODES_DELETED") % nodes.size()
	_validate_document()
	_canvas.queue_redraw()
	if _document.get_path_marker_at(_pending_marker_direction_position) == null:
		_cancel_marker_direction_selection()
		_sync_hover_preview()


func _delete_path_node(path_node: DungeonMapGraphNodeDocument) -> bool:
	if path_node == null or not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
		return false
	_push_undo_snapshot()
	_detach_room_connections_from_path(path_node.id)
	var removed_node := path_node.duplicate_document()
	_document.remove_node(path_node)
	_path_piece_auto_connector.disconnect_removed_piece(_document, removed_node)
	_graph_builder.rebuild_edges(_document)
	_canvas.refresh_selection()
	_selection_label.text = tr(&"DEV_MAP_EDITOR_NODES_DELETED") % 1
	_validate_document()
	_canvas.queue_redraw()
	_sync_hover_preview()
	return true


func _detach_room_connections_from_path(path_node_id: StringName) -> void:
	for room in _document.nodes:
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		for index in range(room.room_entrance_connections.size() - 1, -1, -1):
			if room.room_entrance_connections[index].path_node_id == path_node_id:
				room.room_entrance_connections.remove_at(index)


func _begin_marker_direction_selection(marker_position: Vector2i, is_new_marker: bool = false) -> void:
	_pending_marker_direction_position = marker_position
	_pending_marker_is_new = is_new_marker
	_canvas.set_selected_positions([marker_position])
	_canvas.begin_marker_direction_selection(marker_position)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECT_MARKER_DIRECTION")


func _select_pending_marker_direction(target_position: Vector2i) -> void:
	var offset := target_position - _pending_marker_direction_position
	var direction := 0
	for candidate in PathDirection.get_all_values():
		if PathDirection.get_offset(candidate) == offset:
			direction = candidate
			break
	if not PathDirection.is_valid(direction):
		return
	var marker := _document.get_path_marker_at(_pending_marker_direction_position)
	if marker == null:
		_cancel_marker_direction_selection()
		return
	if marker.marker_connection_direction == direction:
		_push_undo_snapshot()
		_path_marker_connection_policy.disconnect_from_path(_document, marker)
		marker.marker_connection_direction = 0
		_pending_marker_is_new = false
		_graph_builder.rebuild_edges(_document)
		_canvas.begin_marker_direction_selection(marker.grid_position)
		_selection_label.text = tr(&"DEV_MAP_EDITOR_MARKER_CONNECTION_REMOVED")
		_validate_document()
		_canvas.queue_redraw()
		return
	if not _path_marker_connection_policy.can_connect_direction(_document, marker, direction):
		return
	_push_undo_snapshot()
	_path_marker_connection_policy.disconnect_from_path(_document, marker)
	marker.marker_connection_direction = direction
	_path_marker_connection_policy.connect_to_existing_path(_document, marker)
	_pending_marker_is_new = false
	_canvas.begin_marker_direction_selection(marker.grid_position)
	_sync_hover_preview()
	_graph_builder.rebuild_edges(_document)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_MARKER_DIRECTION_SET")
	_validate_document()
	_canvas.queue_redraw()


func _cancel_marker_direction_selection(remove_provisional_marker: bool = false) -> void:
	var removed_provisional_marker := false
	if remove_provisional_marker and _pending_marker_is_new and _document != null:
		var provisional_marker := _document.get_path_marker_at(
			_pending_marker_direction_position
		)
		if provisional_marker != null:
			_document.remove_node(provisional_marker)
			removed_provisional_marker = true
		if not _undo_stack.is_empty():
			_undo_stack.pop_back()
			_update_undo_button()
	_pending_marker_direction_position = Vector2i(-1, -1)
	_pending_marker_is_new = false
	if _canvas != null:
		_canvas.clear_marker_direction_selection()
		_canvas.refresh_selection()
		_canvas.queue_redraw()
	if removed_provisional_marker:
		_graph_builder.rebuild_edges(_document)
		_validate_document()


func _begin_room_connection_selection(
	room: DungeonMapGraphNodeDocument,
	is_new_room: bool
) -> void:
	_pending_room_connection_room_id = room.id
	_pending_room_connection_port_direction = 0
	_pending_room_is_new = is_new_room
	_canvas.set_selected_positions([room.grid_position])
	_canvas.begin_room_port_selection(room.id)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECT_ROOM_PORT")


func _on_room_port_selected(room_id: StringName, port_direction: int) -> void:
	if room_id != _pending_room_connection_room_id \
		or not PathDirection.is_valid(port_direction):
		return
	var room := _document.get_node_by_id(room_id)
	if room == null or room.kind != DungeonMapGraphNodeKind.Value.ROOM:
		_cancel_room_connection_selection(true)
		return
	if _room_adjacency_policy.has_connection_at(_document, room.id, port_direction):
		return
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			_on_room_passage_remove_requested(room.id, port_direction)
			return
	if _room_path_connection_policy.get_connectable_path_nodes(
		_document,
		room,
		port_direction
	).is_empty():
		return
	_pending_room_connection_port_direction = port_direction
	_canvas.begin_room_path_selection(room_id, port_direction)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECT_ROOM_PATH")


func _on_room_passage_remove_requested(room_id: StringName, port_direction: int) -> void:
	var bridge := _room_path_bridge_policy.find_by_room_port(
		_document,
		room_id,
		port_direction
	)
	if bridge != null:
		_suppress_room_pair_passage(
			bridge.first_room_id,
			bridge.first_port_direction,
			bridge.second_room_id,
			bridge.second_port_direction
		)
		return
	var room := _document.get_node_by_id(room_id)
	if room == null or room.kind != DungeonMapGraphNodeKind.Value.ROOM:
		return
	for connection in room.room_entrance_connections:
		if connection.port_direction == port_direction:
			_remove_room_passage(room, connection)
			return


func _on_room_pair_passage_remove_requested(
	first_room_id: StringName,
	first_port_direction: int,
	second_room_id: StringName,
	second_port_direction: int
) -> void:
	_suppress_room_pair_passage(
		first_room_id,
		first_port_direction,
		second_room_id,
		second_port_direction
	)


func _suppress_room_pair_passage(
	first_room_id: StringName,
	first_port_direction: int,
	second_room_id: StringName,
	second_port_direction: int
) -> void:
	for existing in _document.room_passage_suppressions:
		if existing.matches(
			first_room_id,
			first_port_direction,
			second_room_id,
			second_port_direction
		):
			return
	_push_undo_snapshot()
	var suppression := RoomPassageSuppressionDocument.new()
	suppression.first_room_id = first_room_id
	suppression.first_port_direction = first_port_direction
	suppression.second_room_id = second_room_id
	suppression.second_port_direction = second_port_direction
	_document.room_passage_suppressions.append(suppression)
	_remove_room_port_connection(first_room_id, first_port_direction)
	_remove_room_port_connection(second_room_id, second_port_direction)
	_graph_builder.rebuild_edges(_document)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_ROOM_CONNECTION_REMOVED")
	_validate_document()
	_canvas.queue_redraw()


func _remove_room_port_connection(room_id: StringName, port_direction: int) -> void:
	var room := _document.get_node_by_id(room_id)
	if room == null or room.kind != DungeonMapGraphNodeKind.Value.ROOM:
		return
	for index in range(room.room_entrance_connections.size() - 1, -1, -1):
		if room.room_entrance_connections[index].port_direction == port_direction:
			room.room_entrance_connections.remove_at(index)


func _remove_room_passage(
	room: DungeonMapGraphNodeDocument,
	connection: RoomEntranceConnectionDocument
) -> void:
	_push_undo_snapshot()
	room.room_entrance_connections.erase(connection)
	_graph_builder.rebuild_edges(_document)
	if room.id == _pending_room_connection_room_id:
		_pending_room_connection_port_direction = 0
		_canvas.begin_room_port_selection(room.id)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_ROOM_CONNECTION_REMOVED")
	_validate_document()
	_canvas.queue_redraw()


func _on_room_connection_target_selected(
	room_id: StringName,
	port_direction: int,
	path_position: Vector2i
) -> void:
	if room_id != _pending_room_connection_room_id \
		or port_direction != _pending_room_connection_port_direction:
		return
	var room := _document.get_node_by_id(room_id)
	var path_node := _document.get_path_node_at(path_position)
	if not _room_path_connection_policy.can_connect(
		_document,
		room,
		port_direction,
		path_node
	):
		return
	if not _pending_room_is_new:
		_push_undo_snapshot()
	var connection := RoomEntranceConnectionDocument.new()
	connection.port_direction = port_direction
	connection.path_node_id = path_node.id
	room.room_entrance_connections.append(connection)
	_pending_room_is_new = false
	_pending_room_connection_port_direction = 0
	_canvas.begin_room_port_selection(room.id)
	_graph_builder.rebuild_edges(_document)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_ROOM_CONNECTED")
	_validate_document()
	_canvas.queue_redraw()
	_sync_hover_preview()


func _create_room_placement_document(
	grid_position: Vector2i,
	room_anchor: Vector2i,
	room_capacity: int
) -> DungeonMapGraphDocument:
	var preview := _room_placement_planner.create_document(
		_document,
		grid_position,
		room_anchor,
		room_capacity,
		_create_unique_node_id(grid_position)
	)
	if preview != null:
		_graph_builder.rebuild_edges(preview)
	return preview


func _cancel_room_connection_selection(remove_provisional_room: bool) -> void:
	if _pending_room_connection_room_id.is_empty():
		return
	if remove_provisional_room and _pending_room_is_new and _document != null:
		var provisional_room := _document.get_node_by_id(_pending_room_connection_room_id)
		if provisional_room != null:
			_document.remove_node(provisional_room)
		if not _undo_stack.is_empty():
			_undo_stack.pop_back()
		_update_undo_button()
	_pending_room_connection_room_id = &""
	_pending_room_connection_port_direction = 0
	_pending_room_is_new = false
	if _canvas != null:
		_canvas.clear_room_connection_selection()
		_canvas.refresh_selection()
		_canvas.queue_redraw()
	if _document != null:
		_graph_builder.rebuild_edges(_document)
		_validate_document()


func _cancel_pending_room_passage() -> void:
	if _pending_room_connection_room_id.is_empty():
		return
	if PathDirection.is_valid(_pending_room_connection_port_direction):
		_pending_room_connection_port_direction = 0
		_canvas.begin_room_port_selection(_pending_room_connection_room_id)
		_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECT_ROOM_PORT")
		return
	_cancel_room_connection_selection(false)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_ROOM_EDIT_CANCELLED")
	_sync_hover_preview()


func _find_room_at_subcell(subcell_position: Vector2i) -> DungeonMapGraphNodeDocument:
	for index in range(_document.nodes.size() - 1, -1, -1):
		var node := _document.nodes[index]
		if node.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		var anchor := RoomFootprint.resolve_anchor_subcell(
			node.grid_position,
			node.room_subcell_position
		)
		if RoomFootprint.get_subcell_rect(anchor, node.room_capacity).has_point(subcell_position):
			return node
	return null


func _is_path_required_by_room(
	path_node_id: StringName,
	ignored_room_ids: Array[StringName] = []
) -> bool:
	for room in _document.nodes:
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM or room.id in ignored_room_ids:
			continue
		for connection in room.room_entrance_connections:
			if connection.path_node_id == path_node_id:
				return true
	return false


func _fit_canvas_to_available_width() -> void:
	if _canvas == null or _canvas_scroll == null:
		return
	_canvas.fit_to_width(_canvas_scroll.size.x)


func _get_edit_target(
	grid_position: Vector2i,
	selected_kind: DungeonMapGraphNodeKind.Value
) -> DungeonMapGraphNodeDocument:
	if DungeonMapGraphNodeKind.is_path_node(selected_kind):
		return _document.get_path_node_at(grid_position)
	for node in _document.get_nodes_at(grid_position):
		if not DungeonMapGraphNodeKind.is_path_node(node.kind):
			return node
	return null


func _on_canvas_tiles_move_requested(source_positions: Array[Vector2i], delta: Vector2i) -> void:
	if source_positions.size() != 1 or delta == Vector2i.ZERO:
		return
	var source_nodes := _document.get_nodes_at(source_positions[0])
	for source_node in source_nodes:
		if source_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			return
	if source_nodes.is_empty():
		return
	var moved_document := _create_moved_document(source_positions, delta)
	if moved_document == null:
		return
	var destination_positions: Array[Vector2i] = []
	for source_position in source_positions:
		if not _document.get_nodes_at(source_position).is_empty():
			var destination := source_position + delta
			if destination not in destination_positions:
				destination_positions.append(destination)
	_push_undo_snapshot()
	_set_document(moved_document, false)
	_canvas.set_selected_positions(destination_positions)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_MOVED") % destination_positions.size()
	_validate_document()
	_canvas.queue_redraw()


func _create_moved_document(
	source_positions: Array[Vector2i],
	delta: Vector2i
) -> DungeonMapGraphDocument:
	var preview := _document.duplicate_document()
	var moving_nodes: Array[DungeonMapGraphNodeDocument] = []
	var destination_positions: Array[Vector2i] = []
	for source_position in source_positions:
		var destination := source_position + delta
		if destination.x < 0 or destination.y < 0 \
			or destination.x >= preview.grid_size.x \
			or destination.y >= preview.grid_size.y:
			return null
		for node in preview.get_nodes_at(source_position):
			var moving_node := node.duplicate_document()
			if moving_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
				moving_node.room_subcell_position = RoomFootprint.resolve_anchor_subcell(
					moving_node.grid_position,
					moving_node.room_subcell_position
				) + delta * RoomFootprint.SUBCELLS_PER_MAP_CELL
				if not RoomFootprint.is_inside_map(
					moving_node.room_subcell_position,
					moving_node.room_capacity,
					preview.grid_size
				):
					return null
			moving_node.grid_position = destination
			moving_nodes.append(moving_node)
		if destination not in destination_positions:
			destination_positions.append(destination)
	if moving_nodes.is_empty():
		return null

	var removed_positions: Array[Vector2i] = []
	var removed_nodes: Array[DungeonMapGraphNodeDocument] = []
	for position in source_positions + destination_positions:
		if position in removed_positions:
			continue
		for removed_node in preview.get_nodes_at(position):
			removed_nodes.append(removed_node.duplicate_document())
		removed_positions.append(position)
	for removed_position in removed_positions:
		preview.remove_node_at(removed_position)
	for removed_node in removed_nodes:
		if DungeonMapGraphNodeKind.is_path_marker(removed_node.kind):
			_path_marker_connection_policy.disconnect_from_path(preview, removed_node)
		_path_piece_auto_connector.disconnect_removed_piece(preview, removed_node)
	for moving_node in moving_nodes:
		preview.nodes.append(moving_node)
	for destination_position in destination_positions:
		_path_piece_auto_connector.connect_added_piece(preview, destination_position)
		var moved_path := preview.get_path_node_at(destination_position)
		if moved_path != null:
			_room_path_contact_policy.reconcile_path_room_contacts(
				preview,
				moved_path
			)
	_room_path_bridge_policy.connect_rooms_to_paths(preview)
	for moving_node in moving_nodes:
		if DungeonMapGraphNodeKind.is_path_marker(moving_node.kind):
			_path_marker_connection_policy.connect_to_existing_path(preview, moving_node)

	if not _room_placement_clearance_policy.are_all_rooms_clear(preview):
		return null
	var moving_room_ids: Array[StringName] = []
	for moving_node in moving_nodes:
		if moving_node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			moving_room_ids.append(moving_node.id)
	for room in preview.nodes:
		if room.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		var used_port_directions: Array[int] = []
		for connection in room.room_entrance_connections:
			if room.id in moving_room_ids:
				var candidates := _room_path_connection_policy.get_connectable_path_nodes(
					preview,
					room,
					connection.port_direction
				)
				if candidates.is_empty():
					return null
				connection.path_node_id = candidates[0].id
			if connection.port_direction in used_port_directions:
				return null
			used_port_directions.append(connection.port_direction)
			if not _room_path_connection_policy.is_connection_valid(preview, room, connection):
				return null
	_graph_builder.rebuild_edges(preview)
	return preview


func _validate_document() -> void:
	_graph_builder.rebuild_edges(_document)
	var result := _graph_builder.validate(_document)
	_canvas.set_invalid_positions(result.get_invalid_positions())
	if result.is_valid():
		_validation_label.text = tr(&"DEV_MAP_EDITOR_VALID") % [_document.nodes.size(), _document.edges.size()]
	else:
		_validation_label.text = tr(&"DEV_MAP_EDITOR_INVALID") % [", ".join(result.get_errors())]


func _on_new_pressed() -> void:
	_current_path = ""
	_set_document(_create_default_document())


func _on_open_pressed() -> void:
	_open_dialog.popup_centered_ratio(0.8)


func _on_save_pressed() -> void:
	if _current_path.is_empty():
		_save_dialog.popup_centered_ratio(0.8)
	else:
		_save_to_path(_current_path)


func _on_file_opened(path: String) -> void:
	var loaded := ResourceLoader.load(path) as DungeonMapGraphDocument
	if loaded == null:
		_validation_label.text = tr(&"DEV_MAP_EDITOR_OPEN_FAILED")
		return
	_current_path = path
	_set_document(loaded)


func _on_file_saved(path: String) -> void:
	_save_to_path(path if path.get_extension() == "tres" else "%s.tres" % path)


func _save_to_path(path: String) -> void:
	_graph_builder.rebuild_edges(_document)
	var error := ResourceSaver.save(_document, path)
	if error == OK:
		_current_path = path
		_validation_label.text += "\n%s" % tr(&"DEV_MAP_EDITOR_SAVED")
	else:
		_validation_label.text += "\n%s" % (tr(&"DEV_MAP_EDITOR_SAVE_FAILED") % error)


func _on_path_piece_selected(piece_id: StringName, selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	if not selected:
		_clear_palette_selection()
		return
	_has_palette_selection = true
	_active_palette_tool = PaletteTool.NODE
	_selected_path_piece_id = piece_id
	_selected_kind = DungeonMapGraphNodeKind.Value.PATH
	for piece_button in _piece_buttons:
		piece_button.button_pressed = piece_button.get_piece_id() == piece_id
	for room_button in _room_buttons:
		room_button.button_pressed = false
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = false
	_path_eraser_button.button_pressed = false
	_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED_PIECE") % tr(_path_piece_catalog.get_definition(piece_id).get_display_name_key())
	_sync_hover_preview()


func _on_room_selected(capacity: int, selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	if not selected:
		_clear_palette_selection()
		return
	_has_palette_selection = true
	_active_palette_tool = PaletteTool.NODE
	_selected_room_capacity = capacity
	_selected_kind = DungeonMapGraphNodeKind.Value.ROOM
	for piece_button in _piece_buttons:
		piece_button.button_pressed = false
	for room_button in _room_buttons:
		room_button.button_pressed = room_button.get_capacity() == capacity
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = false
	_path_eraser_button.button_pressed = false
	_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED_ROOM") % capacity
	_sync_hover_preview()


func _on_special_node_selected(
	kind: DungeonMapGraphNodeKind.Value,
	selected: bool = true
) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	if not selected:
		_clear_palette_selection()
		return
	_has_palette_selection = true
	_active_palette_tool = PaletteTool.NODE
	_selected_kind = kind
	for piece_button in _piece_buttons:
		piece_button.button_pressed = false
	for room_button in _room_buttons:
		room_button.button_pressed = false
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = node_kind_button.get_kind() == kind
	_path_eraser_button.button_pressed = false
	_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED_NODE") % tr(
		_get_kind_display_key(kind)
	)
	_sync_hover_preview()


func _on_path_eraser_selected(selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	if not selected:
		_clear_palette_selection()
		return
	_has_palette_selection = true
	_active_palette_tool = PaletteTool.PATH_ERASER
	for piece_button in _piece_buttons:
		piece_button.button_pressed = false
	for room_button in _room_buttons:
		room_button.button_pressed = false
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = false
	_path_eraser_button.button_pressed = true
	_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_PATH_ERASER_SELECTED")
	_sync_hover_preview()


func _on_selection_tool_selected(selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	if not selected:
		_clear_palette_selection()
		return
	_has_palette_selection = true
	_active_palette_tool = PaletteTool.SELECTION
	for piece_button in _piece_buttons:
		piece_button.button_pressed = false
	for room_button in _room_buttons:
		room_button.button_pressed = false
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = false
	_path_eraser_button.button_pressed = false
	_selection_button.button_pressed = true
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTION_SELECTED")
	_canvas.clear_hover_preview()


func _erase_dangling_path_at(grid_position: Vector2i) -> void:
	if not _dangling_path_eraser.can_erase_at(_document, grid_position):
		return
	_push_undo_snapshot()
	var erased_count := _dangling_path_eraser.erase_at(_document, grid_position)
	_graph_builder.rebuild_edges(_document)
	_canvas.refresh_selection()
	_selection_label.text = tr(&"DEV_MAP_EDITOR_PATH_ERASED") % erased_count
	_validate_document()
	_canvas.queue_redraw()


func _clear_palette_selection() -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	_has_palette_selection = false
	for piece_button in _piece_buttons:
		piece_button.button_pressed = false
	for room_button in _room_buttons:
		room_button.button_pressed = false
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = false
	if _path_eraser_button != null:
		_path_eraser_button.button_pressed = false
	if _selection_button != null:
		_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_NO_SELECTION")
	_canvas.clear_hover_preview()


func _set_alt_selection_active(active: bool) -> void:
	if _alt_selection_active == active or _canvas == null:
		return
	_alt_selection_active = active
	_canvas.set_temporary_selection_active(active)
	if active:
		_alt_selection_previous_status = _selection_label.text
		_set_all_palette_buttons_unpressed()
		_selection_button.button_pressed = true
		_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTION_SELECTED")
		_canvas.clear_hover_preview()
		return
	_restore_palette_button_selection()
	if _pending_room_connection_room_id.is_empty() \
		and _pending_marker_direction_position == Vector2i(-1, -1):
		_selection_label.text = _alt_selection_previous_status
	_sync_hover_preview()


func _set_all_palette_buttons_unpressed() -> void:
	for piece_button in _piece_buttons:
		piece_button.button_pressed = false
	for room_button in _room_buttons:
		room_button.button_pressed = false
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = false
	if _path_eraser_button != null:
		_path_eraser_button.button_pressed = false
	if _selection_button != null:
		_selection_button.button_pressed = false


func _restore_palette_button_selection() -> void:
	_set_all_palette_buttons_unpressed()
	if not _has_palette_selection:
		return
	match _active_palette_tool:
		PaletteTool.PATH_ERASER:
			_path_eraser_button.button_pressed = true
		PaletteTool.SELECTION:
			_selection_button.button_pressed = true
		_:
			if _selected_kind == DungeonMapGraphNodeKind.Value.PATH:
				for piece_button in _piece_buttons:
					piece_button.button_pressed = piece_button.get_piece_id() == _selected_path_piece_id
			elif _selected_kind == DungeonMapGraphNodeKind.Value.ROOM:
				for room_button in _room_buttons:
					room_button.button_pressed = room_button.get_capacity() == _selected_room_capacity
			else:
				for node_kind_button in _node_kind_buttons:
					node_kind_button.button_pressed = node_kind_button.get_kind() == _selected_kind


func _is_selection_mode_active() -> bool:
	return _active_palette_tool == PaletteTool.SELECTION or _alt_selection_active


func _on_modifier_ids_changed(value: String) -> void:
	_document.modifier_ids.clear()
	for part in value.split(",", false):
		var modifier_id := StringName(part.strip_edges())
		if not modifier_id.is_empty():
			_document.modifier_ids.append(modifier_id)


func _on_undo_pressed() -> void:
	if _undo_stack.is_empty():
		_selection_label.text = tr(&"DEV_MAP_EDITOR_UNDO_EMPTY")
		return
	var previous := _undo_stack.pop_back() as DungeonMapGraphDocument
	_set_document(previous, false)
	_selection_label.text = tr(&"DEV_MAP_EDITOR_UNDONE")
	_update_undo_button()


func _push_undo_snapshot() -> void:
	_undo_stack.append(_document.duplicate_document())
	if _undo_stack.size() > MAX_UNDO_HISTORY:
		_undo_stack.remove_at(0)
	_update_undo_button()


func _update_undo_button() -> void:
	if _undo_button != null:
		_undo_button.disabled = _undo_stack.is_empty()


func _create_unique_node_id(grid_position: Vector2i) -> StringName:
	var base_id := "node_%d_%d" % [grid_position.x, grid_position.y]
	var candidate := StringName(base_id)
	var suffix := 2
	while _has_node_id(candidate):
		candidate = StringName("%s_%d" % [base_id, suffix])
		suffix += 1
	return candidate


func _has_node_id(node_id: StringName) -> bool:
	for node in _document.nodes:
		if node.id == node_id:
			return true
	return false


func _sync_hover_preview() -> void:
	if _canvas == null:
		return
	if not _pending_room_connection_room_id.is_empty() \
		or _pending_marker_direction_position != Vector2i(-1, -1):
		_canvas.clear_hover_preview()
		return
	if not _has_palette_selection:
		_canvas.clear_hover_preview()
		return
	if _is_selection_mode_active():
		_canvas.clear_hover_preview()
		return
	if _active_palette_tool == PaletteTool.PATH_ERASER:
		_canvas.set_path_eraser_preview()
		return
	var piece_id: StringName = _selected_path_piece_id \
		if DungeonMapGraphNodeKind.is_path_node(_selected_kind) else &""
	var room_capacity: int = _selected_room_capacity \
		if _selected_kind == DungeonMapGraphNodeKind.Value.ROOM else 0
	_canvas.set_hover_preview(_selected_kind, piece_id, room_capacity)


func _get_kind_display_key(kind: DungeonMapGraphNodeKind.Value) -> StringName:
	match kind:
		DungeonMapGraphNodeKind.Value.ENTRANCE:
			return &"DEV_MAP_EDITOR_KIND_ENTRANCE"
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			return &"DEV_MAP_EDITOR_KIND_HERO"
		DungeonMapGraphNodeKind.Value.NEST:
			return &"DEV_MAP_EDITOR_KIND_NEST"
		DungeonMapGraphNodeKind.Value.ROOM:
			return &"DEV_MAP_EDITOR_KIND_ROOM"
		DungeonMapGraphNodeKind.Value.FACILITY:
			return &"DEV_MAP_EDITOR_KIND_FACILITY"
	return &"DEV_MAP_EDITOR_KIND_PATH"


func _make_button(label_key: StringName, callback: Callable) -> Button:
	var button := Button.new()
	button.text = tr(label_key)
	button.pressed.connect(callback)
	return button


func _make_heading(label_key: StringName) -> Label:
	var label := Label.new()
	label.text = tr(label_key)
	label.add_theme_font_size_override("font_size", 18)
	return label


func _make_label(label_key: StringName) -> Label:
	var label := Label.new()
	label.text = tr(label_key)
	return label
