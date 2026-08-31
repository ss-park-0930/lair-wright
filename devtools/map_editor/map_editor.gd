extends Control

const ENTRANCE_BOUNDARY_POLICY := preload(
	"res://features/dungeon/infrastructure/authoring/entrance_boundary_policy.gd"
)

enum PaletteTool {
	NODE,
	NODE_ERASER,
	PATH_ERASER,
	SELECTION,
}

enum EditorMode {
	PATH,
	TILE_BUFF,
	MAP_PROPERTIES,
}

const MAX_UNDO_HISTORY := 100
const SHORTCUT_FONT_SIZE := 10
const SHORTCUT_SCROLL_HEIGHT := 120.0
const PALETTE_CONTENT_WIDTH := 232.0
const SIDEBAR_WIDTH := 360.0
const SIDEBAR_CONTENT_WIDTH := 344.0

var _path_piece_catalog: PathPieceCatalog
var _visual_theme_catalog: DungeonVisualThemeCatalog
var _tile_buff_visual_catalog: PrototypeTileBuffVisualCatalog
var _graph_builder: DungeonMapGraphBuilder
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
var _document: DungeonMapGraphDocument
var _canvas: MapEditorCanvas
var _canvas_scroll: ScrollContainer
var _mode_tabs: TabBar
var _path_palette_panel: Control
var _tile_buff_panel: Control
var _map_properties_panel: Control
var _piece_buttons: Array[PathPiecePaletteButton] = []
var _selected_path_piece_id := PrototypePathPieceCatalog.HORIZONTAL_ID
var _room_buttons: Array[RoomPaletteButton] = []
var _node_kind_buttons: Array[NodeKindPaletteButton] = []
var _path_eraser_button: PathEraserPaletteButton
var _node_eraser_button: NodeEraserPaletteButton
var _selection_button: SelectionPaletteButton
var _node_button_group: ButtonGroup
var _active_palette_tool := PaletteTool.NODE
var _selected_kind: DungeonMapGraphNodeKind.Value = DungeonMapGraphNodeKind.Value.PATH
var _selected_room_capacity := 3
var _has_palette_selection := true
var _map_id_edit: LineEdit
var _display_key_edit: LineEdit
var _visual_theme_select: OptionButton
var _random_start_check: CheckBox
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
var _ctrl_node_eraser_active := false
var _ctrl_node_eraser_previous_status := ""
var _editor_mode := EditorMode.PATH
var _selected_tile_buff_position := Vector2i(-1, -1)
var _tile_buff_position_label: Label
var _tile_buff_selection_details_label: Label
var _tile_buff_selection_details_container: VBoxContainer
var _tile_buff_selection_button: Button
var _tile_buff_master_visibility_button: TileBuffVisibilityButton
var _tile_buff_selection_mode := false
var _selected_buff_room_id: StringName = &""
var _tile_buff_inspection_collector := TileBuffInspectionCollector.new()
var _tile_buff_list_container: VBoxContainer
var _tile_buff_list_entries: Array[TileBuffListEntry] = []
var _tile_buff_add_dialog: AcceptDialog
var _tile_buff_add_type_select: OptionButton
var _tile_buff_add_effect_select: OptionButton
var _tile_buff_add_flat_value_spin: SpinBox
var _tile_buff_add_percentage_spin: SpinBox
var _tile_buff_add_duration_seconds_spin: SpinBox
var _tile_buff_add_cooldown_seconds_spin: SpinBox
var _tile_buff_remove_dialog: ConfirmationDialog
var _battle_preview_window: MapBattlePreviewWindow
var _pending_tile_buff_removal_id: StringName = &""
var _editing_tile_buff_id: StringName = &""
var _active_tile_buff_id: StringName = &""
var _hidden_tile_buff_ids: Array[StringName] = []
var _tile_buffs_visible := true
var _tile_buff_stroke_adds := false
var _tile_buff_stroke_changed := false
var _tile_buff_stroke_visited: Array[Vector2i] = []


func _ready() -> void:
	_path_piece_catalog = PrototypePathPieceCatalog.new()
	_visual_theme_catalog = PrototypeDungeonVisualThemeCatalog.new()
	_tile_buff_visual_catalog = PrototypeTileBuffVisualCatalog.new()
	_graph_builder = DungeonMapGraphBuilder.new(_path_piece_catalog)
	_path_piece_auto_connector = PathPieceAutoConnector.new(_path_piece_catalog)
	_node_deletion_planner = MapNodeDeletionPlanner.new(_path_piece_catalog)
	_dangling_path_eraser = DanglingPathEraser.new(_path_piece_catalog)
	_facility_path_connection_policy = FacilityPathConnectionPolicy.new(_path_piece_catalog)
	_path_marker_connection_policy = PathMarkerConnectionPolicy.new(_path_piece_catalog)
	_room_placement_clearance_policy = RoomPlacementClearancePolicy.new(_path_piece_catalog)
	_room_placement_planner = RoomPlacementPlanner.new(_path_piece_catalog)
	_room_path_connection_policy = RoomPathConnectionPolicy.new(_path_piece_catalog)
	_room_adjacency_policy = RoomAdjacencyPolicy.new(_path_piece_catalog)
	_room_path_bridge_policy = RoomPathBridgePolicy.new(_path_piece_catalog)
	_room_path_contact_policy = RoomPathContactPolicy.new(_path_piece_catalog)
	_room_passage_limit_policy = RoomPassageLimitPolicy.new(_path_piece_catalog)
	_build_ui()
	_on_path_piece_selected(_selected_path_piece_id)
	_set_document(_create_default_document())


func _process(_delta: float) -> void:
	if _editor_mode != EditorMode.PATH:
		_set_ctrl_node_eraser_active(false)
		_set_alt_selection_active(false)
		return
	var ctrl_pressed := Input.is_key_pressed(KEY_CTRL)
	if ctrl_pressed:
		_set_alt_selection_active(false)
		_set_ctrl_node_eraser_active(true)
	else:
		_set_ctrl_node_eraser_active(false)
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
			if _editor_mode == EditorMode.TILE_BUFF:
				_on_tile_buff_clear_pressed()
			else:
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
	var palette_stack := VBoxContainer.new()
	palette_stack.name = "MapEditorSidebar"
	palette_stack.custom_minimum_size.x = SIDEBAR_WIDTH
	palette_stack.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	palette_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	palette_stack.add_child(_build_mode_tabs())
	_path_palette_panel = _build_palette()
	_tile_buff_panel = _build_tile_buff_panel()
	_map_properties_panel = _build_map_properties_panel()
	_tile_buff_panel.visible = false
	_map_properties_panel.visible = false
	palette_stack.add_child(_path_palette_panel)
	palette_stack.add_child(_tile_buff_panel)
	palette_stack.add_child(_map_properties_panel)
	body.add_child(palette_stack)

	_canvas_scroll = ScrollContainer.new()
	_canvas_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas = MapEditorCanvas.new()
	_canvas.cell_pressed.connect(_on_canvas_cell_pressed)
	_canvas.path_piece_dropped.connect(_on_canvas_path_piece_dropped)
	_canvas.room_dropped.connect(_on_canvas_room_dropped)
	_canvas.node_kind_dropped.connect(_on_canvas_node_kind_dropped)
	_canvas.node_erase_requested.connect(_on_canvas_node_erase_requested)
	_canvas.tile_buff_stroke_started.connect(_on_tile_buff_stroke_started)
	_canvas.tile_buff_stroke_extended.connect(_on_tile_buff_stroke_extended)
	_canvas.tile_buff_stroke_ended.connect(_on_tile_buff_stroke_ended)
	_canvas.tile_buff_cell_selected.connect(_on_tile_buff_cell_selected)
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

	_tile_buff_add_dialog = _build_tile_buff_add_dialog()
	add_child(_tile_buff_add_dialog)
	_tile_buff_remove_dialog = _build_tile_buff_remove_dialog()
	add_child(_tile_buff_remove_dialog)
	_battle_preview_window = MapBattlePreviewWindow.new()
	_battle_preview_window.name = "MapBattlePreviewWindow"
	_battle_preview_window.visible = false
	add_child(_battle_preview_window)


func _build_mode_tabs() -> TabBar:
	_mode_tabs = TabBar.new()
	_mode_tabs.name = "MapEditorModeTabs"
	_mode_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_tabs.add_tab(tr(&"DEV_MAP_EDITOR_TAB_PATH"))
	_mode_tabs.add_tab(tr(&"DEV_MAP_EDITOR_TAB_TILE_BUFFS"))
	_mode_tabs.add_tab(tr(&"DEV_MAP_EDITOR_TAB_MAP_PROPERTIES"))
	_mode_tabs.tab_changed.connect(_on_editor_mode_tab_changed)
	return _mode_tabs


func _build_toolbar() -> Control:
	var toolbar := HBoxContainer.new()
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_NEW", _on_new_pressed))
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_OPEN", _on_open_pressed))
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_SAVE", _on_save_pressed))
	_undo_button = _make_button(&"DEV_MAP_EDITOR_UNDO", _on_undo_pressed)
	_undo_button.disabled = true
	toolbar.add_child(_undo_button)
	toolbar.add_child(_make_button(&"DEV_MAP_EDITOR_VALIDATE", _validate_document))
	var battle_preview_button := _make_button(
		&"DEV_MAP_EDITOR_BATTLE_PREVIEW",
		_on_battle_preview_pressed
	)
	battle_preview_button.name = "BattlePreviewButton"
	battle_preview_button.tooltip_text = tr(&"DEV_MAP_EDITOR_BATTLE_PREVIEW_TOOLTIP")
	toolbar.add_child(battle_preview_button)
	var theme_label := _make_label(&"DEV_MAP_EDITOR_VISUAL_THEME")
	theme_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toolbar.add_child(theme_label)
	_visual_theme_select = OptionButton.new()
	_visual_theme_select.name = "VisualThemeSelect"
	_visual_theme_select.custom_minimum_size.x = 210.0
	_visual_theme_select.tooltip_text = tr(&"DEV_MAP_EDITOR_BATTLE_THEME_TOOLTIP")
	for definition in _visual_theme_catalog.get_definitions():
		_visual_theme_select.add_item(tr(definition.get_display_name_key()))
		_visual_theme_select.set_item_metadata(
			_visual_theme_select.item_count - 1,
			definition.get_id()
		)
	_visual_theme_select.item_selected.connect(_on_visual_theme_selected)
	toolbar.add_child(_visual_theme_select)
	var title := Label.new()
	title.text = tr(&"DEV_MAP_EDITOR_TITLE")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toolbar.add_child(title)
	return toolbar


func _build_palette() -> Control:
	var panel := VBoxContainer.new()
	panel.name = "PathPalettePanel"
	panel.custom_minimum_size.x = SIDEBAR_WIDTH
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	palette_scroll.name = "NodePaletteScroll"
	palette_scroll.custom_minimum_size.y = 180.0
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
	_node_eraser_button = NodeEraserPaletteButton.new()
	_node_eraser_button.custom_minimum_size = Vector2(56.0, 56.0)
	_node_eraser_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_node_eraser_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_node_eraser_button.button_group = _node_button_group
	_node_eraser_button.configure(tr(&"DEV_MAP_EDITOR_NODE_ERASER"))
	_node_eraser_button.eraser_selected.connect(_on_node_eraser_selected)
	palette_grid.add_child(_node_eraser_button)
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


func _build_tile_buff_panel() -> Control:
	var panel := VBoxContainer.new()
	panel.name = "TileBuffPanel"
	panel.custom_minimum_size.x = SIDEBAR_WIDTH
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(_make_heading(&"DEV_MAP_EDITOR_TILE_BUFFS"))
	var description := Label.new()
	description.text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_HINT")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 12)
	panel.add_child(description)
	_tile_buff_selection_button = Button.new()
	_tile_buff_selection_button.name = "TileBuffSelectionButton"
	_tile_buff_selection_button.text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_SELECTION_MODE")
	_tile_buff_selection_button.toggle_mode = true
	MapEditorPaletteStyle.apply(_tile_buff_selection_button)
	_tile_buff_selection_button.pressed.connect(_on_tile_buff_selection_mode_pressed)
	panel.add_child(_tile_buff_selection_button)
	var master_visibility_row := HBoxContainer.new()
	master_visibility_row.name = "TileBuffMasterVisibilityRow"
	var master_visibility_label := Label.new()
	master_visibility_label.text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_ALL_VISIBILITY")
	master_visibility_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master_visibility_row.add_child(master_visibility_label)
	_tile_buff_master_visibility_button = TileBuffVisibilityButton.new()
	_tile_buff_master_visibility_button.name = "TileBuffMasterVisibilityButton"
	_tile_buff_master_visibility_button.tooltip_text = tr(
		&"DEV_MAP_EDITOR_TILE_BUFF_ALL_VISIBILITY_TOOLTIP"
	)
	_tile_buff_master_visibility_button.button_pressed = true
	_tile_buff_master_visibility_button.toggled.connect(
		_on_all_tile_buffs_visibility_changed
	)
	master_visibility_row.add_child(_tile_buff_master_visibility_button)
	panel.add_child(master_visibility_row)
	panel.add_child(_make_button(&"DEV_MAP_EDITOR_TILE_BUFF_ADD", _on_tile_buff_add_pressed))
	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tile_buff_list_container = VBoxContainer.new()
	_tile_buff_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_tile_buff_list_container)
	panel.add_child(list_scroll)
	return panel


func _build_tile_buff_add_dialog() -> AcceptDialog:
	var dialog := AcceptDialog.new()
	dialog.title = tr(&"DEV_MAP_EDITOR_TILE_BUFF_ADD_DIALOG_TITLE")
	dialog.ok_button_text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_ADD_CONFIRM")
	dialog.confirmed.connect(_on_tile_buff_add_dialog_confirmed)
	dialog.canceled.connect(func() -> void: _editing_tile_buff_id = &"")
	var content := VBoxContainer.new()
	content.custom_minimum_size.x = 420.0
	var hint := Label.new()
	hint.text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_ADD_DIALOG_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)
	var selection_grid := GridContainer.new()
	selection_grid.columns = 2
	selection_grid.add_child(_make_label(&"DEV_MAP_EDITOR_BUFF_STEP_1"))
	_tile_buff_add_type_select = OptionButton.new()
	_tile_buff_add_type_select.name = "TileBuffTypeSelect"
	_tile_buff_add_type_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tile_buff_add_type_select.item_selected.connect(_on_tile_buff_add_type_selected)
	selection_grid.add_child(_tile_buff_add_type_select)
	selection_grid.add_child(_make_label(&"DEV_MAP_EDITOR_BUFF_STEP_2"))
	_tile_buff_add_effect_select = OptionButton.new()
	_tile_buff_add_effect_select.name = "TileBuffEffectSelect"
	_tile_buff_add_effect_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tile_buff_add_effect_select.item_selected.connect(_on_tile_buff_add_effect_selected)
	selection_grid.add_child(_tile_buff_add_effect_select)
	selection_grid.add_child(_make_label(&"DEV_MAP_EDITOR_BUFF_STEP_3"))
	var value_inputs := HBoxContainer.new()
	value_inputs.add_child(_make_label(&"DEV_MAP_EDITOR_BUFF_FLAT_VALUE"))
	_tile_buff_add_flat_value_spin = SpinBox.new()
	_configure_integer_spin(_tile_buff_add_flat_value_spin, 2147483647, "")
	_tile_buff_add_flat_value_spin.name = "TileBuffFlatValueSpin"
	_tile_buff_add_flat_value_spin.value_changed.connect(
		_on_tile_buff_add_numeric_value_changed
	)
	value_inputs.add_child(_tile_buff_add_flat_value_spin)
	value_inputs.add_child(_make_label(&"DEV_MAP_EDITOR_BUFF_PERCENTAGE_VALUE"))
	_tile_buff_add_percentage_spin = SpinBox.new()
	_configure_integer_spin(_tile_buff_add_percentage_spin, 100, "%")
	_tile_buff_add_percentage_spin.name = "TileBuffPercentageSpin"
	_tile_buff_add_percentage_spin.value_changed.connect(
		_on_tile_buff_add_numeric_value_changed
	)
	value_inputs.add_child(_tile_buff_add_percentage_spin)
	selection_grid.add_child(value_inputs)
	selection_grid.add_child(_make_label(&"DEV_MAP_EDITOR_BUFF_STEP_4"))
	var duration_input := HBoxContainer.new()
	_tile_buff_add_duration_seconds_spin = SpinBox.new()
	_configure_integer_spin(_tile_buff_add_duration_seconds_spin, 2147483647, tr(
		&"DEV_MAP_EDITOR_BUFF_SECONDS_SUFFIX"
	))
	_tile_buff_add_duration_seconds_spin.name = "TileBuffDurationSecondsSpin"
	_tile_buff_add_duration_seconds_spin.value_changed.connect(
		_on_tile_buff_add_numeric_value_changed
	)
	duration_input.add_child(_tile_buff_add_duration_seconds_spin)
	duration_input.add_child(_make_label(&"DEV_MAP_EDITOR_BUFF_COOLDOWN"))
	_tile_buff_add_cooldown_seconds_spin = SpinBox.new()
	_configure_integer_spin(_tile_buff_add_cooldown_seconds_spin, 2147483647, tr(
		&"DEV_MAP_EDITOR_BUFF_SECONDS_SUFFIX"
	))
	_tile_buff_add_cooldown_seconds_spin.name = "TileBuffCooldownSecondsSpin"
	_tile_buff_add_cooldown_seconds_spin.value_changed.connect(
		_on_tile_buff_add_numeric_value_changed
	)
	duration_input.add_child(_tile_buff_add_cooldown_seconds_spin)
	var permanent_hint := Label.new()
	permanent_hint.text = tr(&"DEV_MAP_EDITOR_BUFF_ZERO_SECONDS_PERMANENT")
	duration_input.add_child(permanent_hint)
	selection_grid.add_child(duration_input)
	content.add_child(selection_grid)
	dialog.add_child(content)
	return dialog


func _configure_integer_spin(spin: SpinBox, maximum: int, value_suffix: String) -> void:
	spin.min_value = 0.0
	spin.max_value = float(maximum)
	spin.step = 1.0
	spin.value = 0.0
	spin.suffix = value_suffix
	spin.allow_greater = false
	spin.allow_lesser = false
	spin.update_on_text_changed = true
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _build_tile_buff_remove_dialog() -> ConfirmationDialog:
	var dialog := ConfirmationDialog.new()
	dialog.title = tr(&"DEV_MAP_EDITOR_TILE_BUFF_REMOVE_DIALOG_TITLE")
	dialog.ok_button_text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_REMOVE_CONFIRM")
	dialog.confirmed.connect(_on_tile_buff_remove_confirmed)
	dialog.canceled.connect(func() -> void: _pending_tile_buff_removal_id = &"")
	return dialog


func _build_inspector() -> Control:
	var inspector := VBoxContainer.new()
	inspector.name = "MapEditorInspector"
	inspector.custom_minimum_size.x = SIDEBAR_WIDTH
	inspector.size_flags_horizontal = Control.SIZE_SHRINK_END
	inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector.add_child(_build_validation_inspector())
	inspector.add_child(_build_fixed_tile_buff_inspector())
	return inspector


func _build_validation_inspector() -> Control:
	var section := VBoxContainer.new()
	section.name = "MapEditorValidationInspector"
	section.add_child(_make_heading(&"DEV_MAP_EDITOR_VALIDATION"))
	var validation_panel := PanelContainer.new()
	validation_panel.custom_minimum_size.y = 120.0
	var validation_scroll := ScrollContainer.new()
	validation_scroll.name = "MapEditorValidationScroll"
	validation_scroll.custom_minimum_size.y = 110.0
	validation_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	validation_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_validation_label = RichTextLabel.new()
	_validation_label.name = "MapEditorValidationResult"
	_validation_label.bbcode_enabled = true
	_validation_label.fit_content = true
	_validation_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	validation_scroll.add_child(_validation_label)
	validation_panel.add_child(validation_scroll)
	section.add_child(validation_panel)
	return section


func _build_map_properties_panel() -> Control:
	var metadata_scroll := ScrollContainer.new()
	metadata_scroll.name = "MapPropertiesPanel"
	metadata_scroll.custom_minimum_size.x = SIDEBAR_WIDTH
	metadata_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metadata_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	metadata_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	metadata_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var panel := VBoxContainer.new()
	panel.custom_minimum_size.x = SIDEBAR_CONTENT_WIDTH
	panel.add_child(_make_heading(&"DEV_MAP_EDITOR_PROPERTIES"))
	panel.add_child(_make_label(&"DEV_MAP_EDITOR_MAP_ID"))
	_map_id_edit = LineEdit.new()
	_map_id_edit.text_changed.connect(func(value: String) -> void: _document.map_id = StringName(value))
	panel.add_child(_map_id_edit)
	panel.add_child(_make_label(&"DEV_MAP_EDITOR_DISPLAY_KEY"))
	_display_key_edit = LineEdit.new()
	_display_key_edit.text_changed.connect(func(value: String) -> void: _document.display_name_key = StringName(value))
	panel.add_child(_display_key_edit)
	_random_start_check = CheckBox.new()
	_random_start_check.text = tr(&"DEV_MAP_EDITOR_RANDOM_START")
	_random_start_check.toggled.connect(func(value: bool) -> void: _document.allows_random_start = value)
	panel.add_child(_random_start_check)
	metadata_scroll.add_child(panel)
	return metadata_scroll


func _build_fixed_tile_buff_inspector() -> Control:
	var section := VBoxContainer.new()
	section.name = "FixedTileBuffInspector"
	section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.add_child(_make_heading(&"DEV_MAP_EDITOR_TILE_BUFF_INSPECTOR_TITLE"))
	_tile_buff_position_label = Label.new()
	_tile_buff_position_label.text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_SELECTED_EMPTY")
	_tile_buff_position_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tile_buff_position_label.add_theme_font_size_override("font_size", 13)
	section.add_child(_tile_buff_position_label)
	var details_panel := PanelContainer.new()
	details_panel.name = "TileBuffSelectionDetails"
	details_panel.custom_minimum_size.y = 230.0
	details_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var details_scroll := ScrollContainer.new()
	details_scroll.name = "TileBuffSelectionDetailsScroll"
	details_scroll.custom_minimum_size.y = 220.0
	details_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_tile_buff_selection_details_container = VBoxContainer.new()
	_tile_buff_selection_details_container.name = "TileBuffSelectionDetailsContainer"
	_tile_buff_selection_details_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tile_buff_selection_details_label = Label.new()
	_tile_buff_selection_details_label.text = tr(
		&"DEV_MAP_EDITOR_TILE_BUFF_SELECTED_EMPTY"
	)
	_tile_buff_selection_details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tile_buff_selection_details_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tile_buff_selection_details_container.add_child(_tile_buff_selection_details_label)
	details_scroll.add_child(_tile_buff_selection_details_container)
	details_panel.add_child(details_scroll)
	section.add_child(details_panel)
	return section


func _on_editor_mode_tab_changed(tab_index: int) -> void:
	_clear_map_selection()
	_editor_mode = tab_index
	var editing_tile_buffs := _editor_mode == EditorMode.TILE_BUFF
	_path_palette_panel.visible = _editor_mode == EditorMode.PATH
	_tile_buff_panel.visible = editing_tile_buffs
	_map_properties_panel.visible = _editor_mode == EditorMode.MAP_PROPERTIES
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	_set_ctrl_node_eraser_active(false)
	_set_alt_selection_active(false)
	_canvas.set_tile_buff_editing_active(editing_tile_buffs)
	_canvas.set_tile_buff_selection_mode(editing_tile_buffs and _tile_buff_selection_mode)
	if editing_tile_buffs:
		_canvas.clear_hover_preview()
	else:
		_sync_hover_preview()
	_refresh_tile_buff_editor()


func _on_tile_buff_add_pressed() -> void:
	_editing_tile_buff_id = &""
	_set_tile_buff_dialog_mode(false)
	_reset_tile_buff_add_dialog()
	_popup_tile_buff_dialog()


func _popup_tile_buff_dialog() -> void:
	var window_size := get_window().size
	var desired_size := Vector2i(
		mini(540, maxi(320, window_size.x - 48)),
		mini(360, maxi(260, window_size.y - 96))
	)
	_tile_buff_add_dialog.unresizable = true
	_tile_buff_add_dialog.max_size = desired_size
	_tile_buff_add_dialog.popup_centered(desired_size)
	_force_tile_buff_add_dialog_bounds.call_deferred(desired_size)


func _set_tile_buff_dialog_mode(editing: bool) -> void:
	_tile_buff_add_dialog.title = tr(
		&"DEV_MAP_EDITOR_TILE_BUFF_EDIT_DIALOG_TITLE" if editing \
		else &"DEV_MAP_EDITOR_TILE_BUFF_ADD_DIALOG_TITLE"
	)
	_tile_buff_add_dialog.ok_button_text = tr(
		&"DEV_MAP_EDITOR_TILE_BUFF_EDIT_CONFIRM" if editing \
		else &"DEV_MAP_EDITOR_TILE_BUFF_ADD_CONFIRM"
	)


func _force_tile_buff_add_dialog_bounds(desired_size: Vector2i) -> void:
	if _tile_buff_add_dialog == null or not _tile_buff_add_dialog.visible:
		return
	var window_size := get_window().size
	var bounded_size := Vector2i(
		mini(desired_size.x, maxi(320, window_size.x - 48)),
		mini(desired_size.y, maxi(260, window_size.y - 96))
	)
	_tile_buff_add_dialog.max_size = bounded_size
	_tile_buff_add_dialog.size = bounded_size
	_tile_buff_add_dialog.position = Vector2i(
		maxi(24, (window_size.x - bounded_size.x) / 2),
		maxi(48, (window_size.y - bounded_size.y) / 2)
	)


func _reset_tile_buff_add_dialog() -> void:
	_tile_buff_add_type_select.clear()
	_tile_buff_add_type_select.add_item(tr(&"DEV_MAP_EDITOR_BUFF_SELECT_TYPE"))
	for buff_type in PackedInt32Array([
		DungeonMapTileBuffType.Value.ALLY_BENEFICIAL,
		DungeonMapTileBuffType.Value.ALLY_HARMFUL,
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL,
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL,
	]):
		_tile_buff_add_type_select.add_item(
			tr(_get_tile_buff_type_label_key(buff_type)),
			buff_type
		)
	_reset_tile_buff_option(
		_tile_buff_add_effect_select,
		&"DEV_MAP_EDITOR_BUFF_SELECT_EFFECT"
	)
	_reset_tile_buff_numeric_inputs()
	_tile_buff_add_dialog.get_ok_button().disabled = true


func _reset_tile_buff_option(option: OptionButton, placeholder_key: StringName) -> void:
	option.clear()
	option.add_item(tr(placeholder_key))
	option.disabled = true


func _find_option_item_index(option: OptionButton, item_id: int) -> int:
	# Index zero is the placeholder and may share enum ID zero with a valid option.
	for item_index in range(1, option.item_count):
		if option.get_item_id(item_index) == item_id:
			return item_index
	return -1


func _reset_tile_buff_numeric_inputs() -> void:
	for spin in [
		_tile_buff_add_flat_value_spin,
		_tile_buff_add_percentage_spin,
		_tile_buff_add_duration_seconds_spin,
		_tile_buff_add_cooldown_seconds_spin,
	]:
		spin.set_value_no_signal(0.0)
		spin.editable = false


func _on_tile_buff_add_type_selected(item_index: int) -> void:
	_reset_tile_buff_option(
		_tile_buff_add_effect_select,
		&"DEV_MAP_EDITOR_BUFF_SELECT_EFFECT"
	)
	_reset_tile_buff_numeric_inputs()
	_tile_buff_add_dialog.get_ok_button().disabled = true
	if item_index <= 0:
		return
	var buff_type := _tile_buff_add_type_select.get_item_id(item_index)
	_tile_buff_add_effect_select.disabled = false
	for effect in TileBuffAuthoringDefinition.get_effects(buff_type):
		var definition := TileBuffAuthoringDefinition.create(
			buff_type,
			effect,
			0,
			1,
			0,
			0
		)
		_tile_buff_add_effect_select.add_item(
			tr(definition.get_effect_label_key()),
			effect
		)


func _on_tile_buff_add_effect_selected(item_index: int) -> void:
	_reset_tile_buff_numeric_inputs()
	_tile_buff_add_dialog.get_ok_button().disabled = true
	if item_index <= 0 or _tile_buff_add_type_select.selected <= 0:
		return
	_tile_buff_add_flat_value_spin.editable = true
	_tile_buff_add_percentage_spin.editable = true
	_tile_buff_add_duration_seconds_spin.editable = true
	_tile_buff_add_cooldown_seconds_spin.editable = false


func _on_tile_buff_add_numeric_value_changed(_value: float) -> void:
	var has_effect := _tile_buff_add_type_select.selected > 0 \
		and _tile_buff_add_effect_select.selected > 0
	var has_value := _tile_buff_add_flat_value_spin.value > 0.0 \
		or _tile_buff_add_percentage_spin.value > 0.0
	var uses_cooldown := has_effect \
		and _tile_buff_add_duration_seconds_spin.value > 0.0
	_tile_buff_add_cooldown_seconds_spin.editable = uses_cooldown
	if not uses_cooldown:
		_tile_buff_add_cooldown_seconds_spin.set_value_no_signal(0.0)
	_tile_buff_add_dialog.get_ok_button().disabled = not has_effect or not has_value


func _get_pending_tile_buff_authoring_definition() -> TileBuffAuthoringDefinition:
	if _tile_buff_add_type_select.selected <= 0 \
		or _tile_buff_add_effect_select.selected <= 0 \
		or (_tile_buff_add_flat_value_spin.value <= 0.0 \
			and _tile_buff_add_percentage_spin.value <= 0.0):
		return null
	return TileBuffAuthoringDefinition.create(
		_tile_buff_add_type_select.get_selected_id(),
		_tile_buff_add_effect_select.get_selected_id(),
		int(_tile_buff_add_flat_value_spin.value),
		int(_tile_buff_add_percentage_spin.value),
		int(_tile_buff_add_duration_seconds_spin.value),
		int(_tile_buff_add_cooldown_seconds_spin.value)
	)


func _format_tile_buff_values(definition: TileBuffAuthoringDefinition) -> String:
	var flat_key := &"DEV_MAP_EDITOR_BUFF_VALUE_FLAT_INCREASE" \
		if definition.is_increase() \
		else &"DEV_MAP_EDITOR_BUFF_VALUE_FLAT_DECREASE"
	var percentage_key := &"DEV_MAP_EDITOR_BUFF_VALUE_PERCENT_INCREASE" \
		if definition.is_increase() \
		else &"DEV_MAP_EDITOR_BUFF_VALUE_PERCENT_DECREASE"
	return tr(&"DEV_MAP_EDITOR_BUFF_VALUES_COMPOSED") % [
		tr(flat_key) % definition.flat_value,
		tr(percentage_key) % definition.percentage_value,
	]


func _format_tile_buff_duration(definition: TileBuffAuthoringDefinition) -> String:
	if definition.duration_seconds == 0:
		return tr(&"DEV_MAP_EDITOR_BUFF_DURATION_PERMANENT")
	return tr(&"DEV_MAP_EDITOR_BUFF_DURATION_AND_COOLDOWN") % [
		definition.duration_seconds,
		definition.cooldown_seconds,
	]


func _on_tile_buff_add_dialog_confirmed() -> void:
	_tile_buff_add_dialog.hide()
	var definition := _get_pending_tile_buff_authoring_definition()
	var edited_buff_id := _editing_tile_buff_id
	_editing_tile_buff_id = &""
	if definition == null:
		return
	var buff_id := definition.get_buff_id()
	if not edited_buff_id.is_empty():
		_replace_tile_buff_definition(edited_buff_id, definition)
		return
	if buff_id in _document.tile_buff_palette_ids:
		return
	_push_undo_snapshot()
	_document.tile_buff_palette_ids.append(buff_id)
	_hidden_tile_buff_ids.erase(buff_id)
	_set_tile_buff_selection_mode(false)
	_active_tile_buff_id = buff_id
	_clear_buff_inspection_selection()
	_refresh_tile_buff_list()
	_validate_document()


func _on_tile_buff_edit_requested(buff_id: StringName) -> void:
	var definition := TileBuffAuthoringDefinition.from_buff_id(buff_id)
	if definition == null:
		return
	_editing_tile_buff_id = buff_id
	_set_tile_buff_dialog_mode(true)
	_reset_tile_buff_add_dialog()
	var type_index := _find_option_item_index(
		_tile_buff_add_type_select,
		definition.buff_type
	)
	if type_index <= 0:
		_editing_tile_buff_id = &""
		return
	_tile_buff_add_type_select.select(type_index)
	_on_tile_buff_add_type_selected(type_index)
	var effect_index := _find_option_item_index(
		_tile_buff_add_effect_select,
		definition.effect
	)
	if effect_index <= 0:
		_editing_tile_buff_id = &""
		return
	_tile_buff_add_effect_select.select(effect_index)
	_on_tile_buff_add_effect_selected(effect_index)
	_tile_buff_add_flat_value_spin.set_value_no_signal(float(definition.flat_value))
	_tile_buff_add_percentage_spin.set_value_no_signal(
		float(definition.percentage_value)
	)
	_tile_buff_add_duration_seconds_spin.set_value_no_signal(
		float(definition.duration_seconds)
	)
	_on_tile_buff_add_numeric_value_changed(0.0)
	_tile_buff_add_cooldown_seconds_spin.set_value_no_signal(
		float(definition.cooldown_seconds)
	)
	_popup_tile_buff_dialog()


func _replace_tile_buff_definition(
	old_buff_id: StringName,
	definition: TileBuffAuthoringDefinition
) -> void:
	var new_buff_id := definition.get_buff_id()
	if old_buff_id == new_buff_id:
		return
	_push_undo_snapshot()
	var old_index := _document.tile_buff_palette_ids.find(old_buff_id)
	var merges_existing := new_buff_id in _document.tile_buff_palette_ids
	if merges_existing:
		while old_buff_id in _document.tile_buff_palette_ids:
			_document.tile_buff_palette_ids.erase(old_buff_id)
	elif old_index >= 0:
		_document.tile_buff_palette_ids[old_index] = new_buff_id
	else:
		_document.tile_buff_palette_ids.append(new_buff_id)
	for tile_buff_set in _document.tile_buff_sets:
		var already_has_new := false
		for buff in tile_buff_set.buffs:
			if buff.buff_id == new_buff_id:
				already_has_new = true
				break
		for buff_index in range(tile_buff_set.buffs.size() - 1, -1, -1):
			var buff := tile_buff_set.buffs[buff_index]
			if buff.buff_id != old_buff_id:
				continue
			if already_has_new:
				tile_buff_set.buffs.remove_at(buff_index)
				continue
			buff.buff_id = new_buff_id
			buff.buff_type = definition.buff_type
			already_has_new = true
	var old_was_hidden := old_buff_id in _hidden_tile_buff_ids
	var new_was_hidden := new_buff_id in _hidden_tile_buff_ids
	_hidden_tile_buff_ids.erase(old_buff_id)
	if not merges_existing and old_was_hidden \
		and new_buff_id not in _hidden_tile_buff_ids:
		_hidden_tile_buff_ids.append(new_buff_id)
	elif merges_existing and not old_was_hidden and new_was_hidden:
		_hidden_tile_buff_ids.erase(new_buff_id)
	if _active_tile_buff_id == old_buff_id:
		_active_tile_buff_id = new_buff_id
	_refresh_tile_buff_list()
	_refresh_tile_buff_editor()
	_validate_document()
	_canvas.queue_redraw()


func _on_tile_buff_selected(buff_id: StringName) -> void:
	_set_tile_buff_selection_mode(false)
	_active_tile_buff_id = &"" if _active_tile_buff_id == buff_id else buff_id
	_clear_buff_inspection_selection()
	for entry in _tile_buff_list_entries:
		entry.set_selected(entry.get_buff_id() == _active_tile_buff_id)
	_canvas.set_active_tile_buff_id(_active_tile_buff_id)


func _clear_buff_inspection_selection() -> void:
	_selected_tile_buff_position = Vector2i(-1, -1)
	_selected_buff_room_id = &""
	if _canvas != null:
		_canvas.set_selected_tile_buff_position(_selected_tile_buff_position)
	_refresh_tile_buff_editor()


func _clear_map_selection() -> void:
	if _canvas != null:
		_canvas.clear_selection()
	_clear_buff_inspection_selection()


func _on_tile_buff_selection_mode_pressed() -> void:
	_set_tile_buff_selection_mode(_tile_buff_selection_button.button_pressed)


func _set_tile_buff_selection_mode(active: bool) -> void:
	var changed := _tile_buff_selection_mode != active
	_tile_buff_selection_mode = active
	if _tile_buff_selection_button != null:
		_tile_buff_selection_button.set_pressed_no_signal(active)
	if active:
		_active_tile_buff_id = &""
	if changed:
		_clear_map_selection()
	for entry in _tile_buff_list_entries:
		entry.set_selected(not active and entry.get_buff_id() == _active_tile_buff_id)
	if _canvas != null:
		_canvas.set_tile_buff_selection_mode(active)
		_canvas.set_active_tile_buff_id(_active_tile_buff_id)


func _on_tile_buff_cell_selected(grid_position: Vector2i) -> void:
	if _editor_mode != EditorMode.TILE_BUFF or not _tile_buff_selection_mode:
		return
	_selected_tile_buff_position = grid_position
	_selected_buff_room_id = &""
	_canvas.set_selected_tile_buff_position(grid_position)
	_refresh_tile_buff_editor()


func _on_tile_buff_visibility_changed(buff_id: StringName, visible_on_map: bool) -> void:
	if visible_on_map:
		_hidden_tile_buff_ids.erase(buff_id)
	elif buff_id not in _hidden_tile_buff_ids:
		_hidden_tile_buff_ids.append(buff_id)
	_canvas.set_hidden_tile_buff_ids(_hidden_tile_buff_ids)


func _on_all_tile_buffs_visibility_changed(visible_on_map: bool) -> void:
	_tile_buffs_visible = visible_on_map
	_canvas.set_tile_buffs_visible(_tile_buffs_visible)


func _on_tile_buff_remove_requested(buff_id: StringName) -> void:
	_pending_tile_buff_removal_id = buff_id
	var definition := _get_tile_buff_definition(buff_id)
	var applied_tile_count := 0
	for tile_buff_set in _document.tile_buff_sets:
		for buff in tile_buff_set.buffs:
			if buff.buff_id == buff_id:
				applied_tile_count += 1
				break
	_tile_buff_remove_dialog.dialog_text = tr(
		&"DEV_MAP_EDITOR_TILE_BUFF_REMOVE_DIALOG_MESSAGE"
	) % [_format_tile_buff_display_name(buff_id), applied_tile_count]
	_tile_buff_remove_dialog.popup_centered_clamped(Vector2i(460, 220), 0.72)


func _on_tile_buff_remove_confirmed() -> void:
	_tile_buff_remove_dialog.hide()
	if _pending_tile_buff_removal_id.is_empty():
		return
	var removed_buff_id := _pending_tile_buff_removal_id
	_pending_tile_buff_removal_id = &""
	_push_undo_snapshot()
	while removed_buff_id in _document.tile_buff_palette_ids:
		_document.tile_buff_palette_ids.erase(removed_buff_id)
	for tile_buff_set_index in range(_document.tile_buff_sets.size() - 1, -1, -1):
		var tile_buff_set := _document.tile_buff_sets[tile_buff_set_index]
		for buff_index in range(tile_buff_set.buffs.size() - 1, -1, -1):
			if tile_buff_set.buffs[buff_index].buff_id == removed_buff_id:
				tile_buff_set.buffs.remove_at(buff_index)
		if tile_buff_set.is_empty():
			_document.tile_buff_sets.remove_at(tile_buff_set_index)
	_hidden_tile_buff_ids.erase(removed_buff_id)
	if _active_tile_buff_id == removed_buff_id:
		_active_tile_buff_id = &""
	_refresh_tile_buff_list()
	_refresh_tile_buff_editor()
	_validate_document()
	_canvas.queue_redraw()


func _on_tile_buff_stroke_started(
	grid_position: Vector2i,
	removes: bool = false
) -> void:
	if _editor_mode != EditorMode.TILE_BUFF or _active_tile_buff_id.is_empty():
		return
	_selected_tile_buff_position = grid_position
	_selected_buff_room_id = &""
	_canvas.set_selected_tile_buff_position(grid_position)
	_tile_buff_stroke_adds = not removes
	_tile_buff_stroke_changed = false
	_tile_buff_stroke_visited.clear()
	_apply_tile_buff_stroke_position(grid_position)


func _on_tile_buff_stroke_extended(grid_position: Vector2i) -> void:
	if _editor_mode != EditorMode.TILE_BUFF or _active_tile_buff_id.is_empty():
		return
	_selected_tile_buff_position = grid_position
	_selected_buff_room_id = &""
	_canvas.set_selected_tile_buff_position(grid_position)
	_apply_tile_buff_stroke_position(grid_position)


func _on_tile_buff_stroke_ended() -> void:
	if not _tile_buff_stroke_changed:
		return
	_validate_document()
	_canvas.queue_redraw()
	_refresh_tile_buff_editor()
	_refresh_tile_buff_list()
	_tile_buff_stroke_changed = false


func _apply_tile_buff_stroke_position(grid_position: Vector2i) -> void:
	if grid_position in _tile_buff_stroke_visited:
		return
	_tile_buff_stroke_visited.append(grid_position)
	var tile_buff_set := _document.get_tile_buff_set_at(grid_position)
	if _tile_buff_stroke_adds:
		if _tile_has_buff(grid_position, _active_tile_buff_id):
			return
		if not _tile_buff_stroke_changed:
			_push_undo_snapshot()
		if tile_buff_set == null:
			tile_buff_set = DungeonMapTileBuffSetDocument.new()
			tile_buff_set.grid_position = grid_position
			_document.tile_buff_sets.append(tile_buff_set)
		var definition := _get_tile_buff_definition(_active_tile_buff_id)
		var buff := DungeonMapTileBuffDocument.new()
		buff.buff_id = definition.buff_id
		buff.buff_type = definition.buff_type
		tile_buff_set.buffs.append(buff)
	else:
		if tile_buff_set == null \
			or not _tile_has_buff(grid_position, _active_tile_buff_id):
			return
		if not _tile_buff_stroke_changed:
			_push_undo_snapshot()
		for buff_index in range(tile_buff_set.buffs.size() - 1, -1, -1):
			if tile_buff_set.buffs[buff_index].buff_id == _active_tile_buff_id:
				tile_buff_set.buffs.remove_at(buff_index)
		if tile_buff_set.is_empty():
			_document.remove_tile_buff_set_at(grid_position)
	_tile_buff_stroke_changed = true
	_canvas.queue_redraw()
	_refresh_tile_buff_editor()


func _tile_has_buff(grid_position: Vector2i, buff_id: StringName) -> bool:
	var tile_buff_set := _document.get_tile_buff_set_at(grid_position)
	if tile_buff_set == null:
		return false
	for buff in tile_buff_set.buffs:
		if buff.buff_id == buff_id:
			return true
	return false


func _on_tile_buff_clear_pressed() -> void:
	if _document == null or _selected_tile_buff_position == Vector2i(-1, -1) \
		or _document.get_tile_buff_set_at(_selected_tile_buff_position) == null:
		return
	_push_undo_snapshot()
	_document.remove_tile_buff_set_at(_selected_tile_buff_position)
	_validate_document()
	_canvas.queue_redraw()
	_refresh_tile_buff_editor()
	_refresh_tile_buff_list()


func _refresh_tile_buff_editor() -> void:
	if _tile_buff_position_label == null \
		or _tile_buff_selection_details_container == null:
		return
	for child in _tile_buff_selection_details_container.get_children():
		if child == _tile_buff_selection_details_label:
			continue
		_tile_buff_selection_details_container.remove_child(child)
		child.queue_free()
	if _document == null or _selected_tile_buff_position == Vector2i(-1, -1):
		_tile_buff_position_label.text = tr(&"DEV_MAP_EDITOR_TILE_BUFF_SELECTED_EMPTY")
		_tile_buff_selection_details_label.text = tr(
			&"DEV_MAP_EDITOR_TILE_BUFF_SELECTED_EMPTY"
		)
		return
	var selected_room := _document.get_node_by_id(_selected_buff_room_id)
	if (not _selected_buff_room_id.is_empty() and selected_room == null) \
		or (selected_room != null \
			and not DungeonMapGraphNodeKind.is_room_node(selected_room.kind)):
		selected_room = null
		_selected_buff_room_id = &""
	var inspection_items: Array[TileBuffInspectionItem] = []
	if selected_room != null:
		inspection_items = _tile_buff_inspection_collector.collect_for_room(
			_document,
			selected_room
		)
		_tile_buff_position_label.text = tr(
			&"DEV_MAP_EDITOR_ROOM_BUFF_SELECTION"
		) % [selected_room.room_capacity, inspection_items.size()]
	else:
		inspection_items = _tile_buff_inspection_collector.collect_for_cell(
			_document,
			_selected_tile_buff_position
		)
		var selection_key := &"DEV_MAP_EDITOR_PATH_BUFF_SELECTION" \
			if _document.get_path_node_at(_selected_tile_buff_position) != null \
			else &"DEV_MAP_EDITOR_TILE_BUFF_SELECTION"
		_tile_buff_position_label.text = tr(selection_key) % [
			_selected_tile_buff_position.x,
			_selected_tile_buff_position.y,
			inspection_items.size(),
		]
	if inspection_items.is_empty():
		_tile_buff_selection_details_label.text = tr(
			&"DEV_MAP_EDITOR_TILE_BUFF_SELECTED_NONE"
		)
		return
	_tile_buff_selection_details_label.text = tr(
		&"DEV_MAP_EDITOR_TILE_BUFF_DETAILS_COUNT"
	) % inspection_items.size()
	for item in inspection_items:
		var card := TileBuffDetailsCard.new()
		var source_text := tr(&"DEV_MAP_EDITOR_TILE_BUFF_SOURCE")
		if selected_room != null:
			source_text = tr(&"DEV_MAP_EDITOR_ROOM_BUFF_SOURCE_COUNT") \
				% item.source_tile_count
		card.configure(
			_get_tile_buff_definition(item.buff_id),
			_format_tile_buff_display_name(item.buff_id),
			source_text
		)
		_tile_buff_selection_details_container.add_child(card)


func _refresh_tile_buff_list() -> void:
	if _tile_buff_list_container == null or _document == null:
		return
	for child in _tile_buff_list_container.get_children():
		child.queue_free()
	_tile_buff_list_entries.clear()
	var buff_ids := _collect_tile_buff_list_ids()
	if _active_tile_buff_id not in buff_ids:
		_active_tile_buff_id = buff_ids[0] \
			if not _tile_buff_selection_mode and not buff_ids.is_empty() else &""
	for buff_id in buff_ids:
		var definition := _get_tile_buff_definition(buff_id)
		var entry := TileBuffListEntry.new()
		entry.configure(
			definition,
			_format_tile_buff_display_name(buff_id),
			_format_tile_buff_application_rate(buff_id),
			buff_id not in _hidden_tile_buff_ids,
			tr(&"DEV_MAP_EDITOR_TILE_BUFF_VISIBILITY_TOOLTIP"),
			tr(&"DEV_MAP_EDITOR_TILE_BUFF_MENU_TOOLTIP"),
			tr(&"DEV_MAP_EDITOR_TILE_BUFF_EDIT_MENU_ITEM"),
			tr(&"DEV_MAP_EDITOR_TILE_BUFF_REMOVE_MENU_ITEM")
		)
		entry.buff_selected.connect(_on_tile_buff_selected)
		entry.buff_visibility_changed.connect(_on_tile_buff_visibility_changed)
		entry.buff_edit_requested.connect(_on_tile_buff_edit_requested)
		entry.buff_remove_requested.connect(_on_tile_buff_remove_requested)
		entry.set_selected(buff_id == _active_tile_buff_id)
		_tile_buff_list_entries.append(entry)
		_tile_buff_list_container.add_child(entry)
	_canvas.set_active_tile_buff_id(_active_tile_buff_id)
	_canvas.set_hidden_tile_buff_ids(_hidden_tile_buff_ids)
	_canvas.set_tile_buff_selection_mode(_tile_buff_selection_mode)


func _format_tile_buff_application_rate(buff_id: StringName) -> String:
	var total_tile_count := _document.grid_size.x * _document.grid_size.y
	if total_tile_count <= 0:
		return tr(&"DEV_MAP_EDITOR_TILE_BUFF_APPLICATION_RATE") % 0.0
	var applied_tile_count := 0
	for tile_buff_set in _document.tile_buff_sets:
		for buff in tile_buff_set.buffs:
			if buff.buff_id == buff_id:
				applied_tile_count += 1
				break
	var rate := float(applied_tile_count) * 100.0 / float(total_tile_count)
	return tr(&"DEV_MAP_EDITOR_TILE_BUFF_APPLICATION_RATE") % rate


func _collect_tile_buff_list_ids() -> Array[StringName]:
	var result := _document.tile_buff_palette_ids.duplicate()
	for tile_buff_set in _document.tile_buff_sets:
		for buff in tile_buff_set.buffs:
			if buff.buff_id not in result:
				result.append(buff.buff_id)
	return result


func _get_tile_buff_definition(buff_id: StringName) -> TileBuffVisualDefinition:
	var definition := _tile_buff_visual_catalog.get_definition(buff_id)
	if definition != null:
		return definition
	var authored_definition := TileBuffAuthoringDefinition.from_buff_id(buff_id)
	if authored_definition != null:
		return _tile_buff_visual_catalog.get_definition_or_fallback(
			buff_id,
			authored_definition.buff_type
		)
	var buff_type := DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
	for tile_buff_set in _document.tile_buff_sets:
		for buff in tile_buff_set.buffs:
			if buff.buff_id == buff_id:
				buff_type = buff.buff_type
				return _tile_buff_visual_catalog.get_definition_or_fallback(buff_id, buff_type)
	return _tile_buff_visual_catalog.get_definition_or_fallback(buff_id, buff_type)


func _format_tile_buff_display_name(buff_id: StringName) -> String:
	var authored_definition := TileBuffAuthoringDefinition.from_buff_id(buff_id)
	if authored_definition == null:
		var visual_definition := _get_tile_buff_definition(buff_id)
		return tr(visual_definition.display_name_key)
	return tr(&"DEV_MAP_EDITOR_BUFF_COMPOSED_NAME") % [
		tr(authored_definition.get_effect_label_key()),
		_format_tile_buff_values(authored_definition),
		tr(_get_tile_buff_type_label_key(authored_definition.buff_type)),
		_format_tile_buff_duration(authored_definition),
	]


func _get_tile_buff_type_label_key(
	buff_type: DungeonMapTileBuffType.Value
) -> StringName:
	match buff_type:
		DungeonMapTileBuffType.Value.ALLY_HARMFUL:
			return &"DEV_MAP_EDITOR_BUFF_TYPE_ALLY_HARMFUL"
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL:
			return &"DEV_MAP_EDITOR_BUFF_TYPE_ENEMY_BENEFICIAL"
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL:
			return &"DEV_MAP_EDITOR_BUFF_TYPE_ENEMY_HARMFUL"
		_:
			return &"DEV_MAP_EDITOR_BUFF_TYPE_ALLY_BENEFICIAL"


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
	_canvas.set_tile_buff_visual_catalog(_tile_buff_visual_catalog)
	_canvas.set_document(_document)
	_sync_visual_theme()
	_canvas.set_tile_buffs_visible(_tile_buffs_visible)
	_canvas.set_tile_buff_editing_active(_editor_mode == EditorMode.TILE_BUFF)
	_canvas.set_selected_tile_buff_position(_selected_tile_buff_position)
	if clear_undo_history:
		_fit_canvas_to_available_width.call_deferred()
	_sync_hover_preview()
	_map_id_edit.text = String(_document.map_id)
	_display_key_edit.text = String(_document.display_name_key)
	_random_start_check.button_pressed = _document.allows_random_start
	_refresh_tile_buff_list()
	_refresh_tile_buff_editor()
	_refresh_objective_palette_availability()
	_validate_document()


func _on_visual_theme_selected(index: int) -> void:
	if _document == null or index < 0 or index >= _visual_theme_select.item_count:
		return
	_document.visual_theme_id = StringName(_visual_theme_select.get_item_metadata(index))
	_sync_visual_theme()


func _on_battle_preview_pressed() -> void:
	if _document == null or _battle_preview_window == null:
		return
	var definition := _visual_theme_catalog.get_definition(_document.visual_theme_id)
	if definition == null:
		definition = _visual_theme_catalog.get_default_definition()
	_battle_preview_window.show_preview(
		_document.duplicate_document(),
		definition,
		_path_piece_catalog
	)


func _sync_visual_theme() -> void:
	if _canvas == null or _visual_theme_catalog == null or _document == null:
		return
	var definition := _visual_theme_catalog.get_definition(_document.visual_theme_id)
	if definition == null:
		definition = _visual_theme_catalog.get_default_definition()
	_canvas.set_visual_theme(definition)
	if _visual_theme_select == null:
		return
	for index in range(_visual_theme_select.item_count):
		if StringName(_visual_theme_select.get_item_metadata(index)) == definition.get_id():
			_visual_theme_select.select(index)
			return


func _create_default_document() -> DungeonMapGraphDocument:
	return PrototypeDungeonMapGraphFactory.new(_path_piece_catalog).create()


func _on_canvas_cell_pressed(
	grid_position: Vector2i,
	subcell_position: Vector2i,
	erase: bool
) -> void:
	if _editor_mode == EditorMode.MAP_PROPERTIES:
		return
	_select_buff_inspection_target(grid_position, subcell_position)
	if not _pending_room_connection_room_id.is_empty():
		if erase:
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
		return
	if _pending_marker_direction_position != Vector2i(-1, -1):
		if erase:
			return
		_select_pending_marker_direction(grid_position)
		return
	if _is_selection_mode_active():
		_canvas.clear_selection()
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


func _select_buff_inspection_target(
	grid_position: Vector2i,
	subcell_position: Vector2i
) -> void:
	if _document == null \
		or grid_position.x < 0 or grid_position.y < 0 \
		or grid_position.x >= _document.grid_size.x \
		or grid_position.y >= _document.grid_size.y:
		return
	_selected_tile_buff_position = grid_position
	var room := _find_room_at_subcell(subcell_position)
	_selected_buff_room_id = room.id if room != null else &""
	_canvas.set_selected_tile_buff_position(grid_position)
	_refresh_tile_buff_editor()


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


func _on_canvas_node_erase_requested(node_id: StringName) -> void:
	var deleted_document := _node_deletion_planner.create_document(_document, node_id)
	if deleted_document == null:
		return
	_push_undo_snapshot()
	_set_document(deleted_document, false)
	_canvas.clear_selection()
	_selection_label.text = tr(&"DEV_MAP_EDITOR_NODES_DELETED") % 1


func _apply_canvas_edit(
	grid_position: Vector2i,
	erase: bool,
	piece_id: StringName,
	room_subcell_position: Vector2i = RoomFootprint.UNSET_SUBCELL_POSITION
) -> void:
	if erase:
		return
	var selected_kind := _selected_kind
	var existing_node := _get_edit_target(grid_position, selected_kind)
	if selected_kind == DungeonMapGraphNodeKind.Value.FACILITY \
		and not _facility_path_connection_policy.can_place_at(_document, grid_position):
		return
	if selected_kind == DungeonMapGraphNodeKind.Value.ENTRANCE \
		and not ENTRANCE_BOUNDARY_POLICY.is_on_boundary(grid_position, _document.grid_size):
		return
	if DungeonMapGraphNodeKind.is_objective_room(selected_kind):
		var existing_objective := _document.get_node_by_kind(selected_kind)
		if existing_objective != null:
			_begin_room_connection_selection(existing_objective, false)
			return
		var ignored_objective_id := existing_node.id \
			if existing_node != null \
				and DungeonMapGraphNodeKind.is_objective_room(existing_node.kind) \
			else &""
		if not _objective_room_placement_policy.can_place(
			_document,
			grid_position,
			ignored_objective_id
		):
			return
		var objective_anchor := DungeonObjectiveRoomFootprint.get_anchor_subcell(
			grid_position
		)
		var objective_document := _room_placement_planner.create_document(
			_document,
			grid_position,
			objective_anchor,
			DungeonObjectiveRoomFootprint.CAPACITY,
			_create_unique_node_id(grid_position),
			selected_kind
		)
		if objective_document == null:
			return
		_push_undo_snapshot()
		_set_document(objective_document, false)
		_clear_buff_inspection_selection()
		_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED") % [
			grid_position.x,
			grid_position.y,
		]
		_sync_hover_preview()
		return
	if DungeonMapGraphNodeKind.is_path_node(selected_kind) \
		and _document.get_facility_node_at(grid_position) != null:
		return
	if DungeonMapGraphNodeKind.is_path_node(selected_kind):
		var path_preview := _canvas.create_path_change_preview_document(
			grid_position,
			selected_kind,
			piece_id
		)
		if path_preview == null \
			or not _room_placement_clearance_policy.are_all_rooms_clear(path_preview) \
			or not _room_passage_limit_policy.are_all_rooms_within_limit(path_preview):
			return
	if selected_kind == DungeonMapGraphNodeKind.Value.ROOM:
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
		_clear_buff_inspection_selection()
		_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED_ROOM") % _selected_room_capacity
		_sync_hover_preview()
		return
	_push_undo_snapshot()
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
	node.room_capacity = _selected_room_capacity \
		if node.kind == DungeonMapGraphNodeKind.Value.ROOM \
		else DungeonObjectiveRoomFootprint.CAPACITY \
		if DungeonMapGraphNodeKind.is_objective_room(node.kind) else 0
	node.room_subcell_position = room_subcell_position \
		if node.kind == DungeonMapGraphNodeKind.Value.ROOM \
		else DungeonObjectiveRoomFootprint.get_anchor_subcell(node.grid_position) \
		if DungeonMapGraphNodeKind.is_objective_room(node.kind) \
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
	if DungeonMapGraphNodeKind.is_path_marker(selected_kind):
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
		if DungeonMapGraphNodeKind.is_room_node(node.kind):
			deleting_room_ids.append(node.id)
	for node in nodes:
		if DungeonMapGraphNodeKind.is_path_node(node.kind) \
			and _is_path_required_by_room(node.id, deleting_room_ids):
			return
	_push_undo_snapshot()
	for node in nodes:
		var removed_node := node.duplicate_document()
		if DungeonMapGraphNodeKind.is_path_marker(removed_node.kind):
			_path_marker_connection_policy.disconnect_for_marker_removal(
				_document,
				removed_node
			)
		_document.remove_node(node)
		if DungeonMapGraphNodeKind.is_path_node(removed_node.kind):
			_path_piece_auto_connector.disconnect_removed_piece(_document, removed_node)
	for index in range(_document.room_passage_suppressions.size() - 1, -1, -1):
		var suppression := _document.room_passage_suppressions[index]
		if suppression.first_room_id in deleting_room_ids \
			or suppression.second_room_id in deleting_room_ids:
			_document.room_passage_suppressions.remove_at(index)
	_graph_builder.rebuild_edges(_document)
	_refresh_objective_palette_availability()
	_canvas.refresh_selection()
	_selection_label.text = tr(&"DEV_MAP_EDITOR_NODES_DELETED") % nodes.size()
	_validate_document()
	_canvas.queue_redraw()
	if _document.get_path_marker_at(_pending_marker_direction_position) == null:
		_cancel_marker_direction_selection()
		_sync_hover_preview()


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
	if room == null or not DungeonMapGraphNodeKind.is_room_node(room.kind):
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
	if room == null or not DungeonMapGraphNodeKind.is_room_node(room.kind):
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
	if room == null or not DungeonMapGraphNodeKind.is_room_node(room.kind):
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
	if not _room_passage_limit_policy.can_add_passage(
		_document,
		room,
		port_direction
	) or not _room_path_connection_policy.can_connect(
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
		if not DungeonMapGraphNodeKind.is_room_node(node.kind):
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
		if not DungeonMapGraphNodeKind.is_room_node(room.kind) or room.id in ignored_room_ids:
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
	_clear_map_selection()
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
	_node_eraser_button.button_pressed = false
	_path_eraser_button.button_pressed = false
	_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED_PIECE") % tr(_path_piece_catalog.get_definition(piece_id).get_display_name_key())
	_sync_hover_preview()


func _on_room_selected(capacity: int, selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	_clear_map_selection()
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
	_node_eraser_button.button_pressed = false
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
	_clear_map_selection()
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
	_node_eraser_button.button_pressed = false
	_path_eraser_button.button_pressed = false
	_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_SELECTED_NODE") % tr(
		_get_kind_display_key(kind)
	)
	_sync_hover_preview()


func _on_path_eraser_selected(selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	_clear_map_selection()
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
	_node_eraser_button.button_pressed = false
	_path_eraser_button.button_pressed = true
	_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_PATH_ERASER_SELECTED")
	_sync_hover_preview()


func _on_node_eraser_selected(selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	_clear_map_selection()
	if not selected:
		_clear_palette_selection()
		return
	_has_palette_selection = true
	_active_palette_tool = PaletteTool.NODE_ERASER
	_set_all_palette_buttons_unpressed()
	_node_eraser_button.button_pressed = true
	_selection_label.text = tr(&"DEV_MAP_EDITOR_NODE_ERASER_SELECTED")
	_sync_hover_preview()


func _on_selection_tool_selected(selected: bool = true) -> void:
	_cancel_marker_direction_selection(false)
	_cancel_room_connection_selection(true)
	_clear_map_selection()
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
	_node_eraser_button.button_pressed = false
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
	_clear_map_selection()
	_has_palette_selection = false
	for piece_button in _piece_buttons:
		piece_button.button_pressed = false
	for room_button in _room_buttons:
		room_button.button_pressed = false
	for node_kind_button in _node_kind_buttons:
		node_kind_button.button_pressed = false
	if _path_eraser_button != null:
		_path_eraser_button.button_pressed = false
	if _node_eraser_button != null:
		_node_eraser_button.button_pressed = false
	if _selection_button != null:
		_selection_button.button_pressed = false
	_selection_label.text = tr(&"DEV_MAP_EDITOR_NO_SELECTION")
	_canvas.clear_hover_preview()


func _set_alt_selection_active(active: bool) -> void:
	if _alt_selection_active == active or _canvas == null:
		return
	_alt_selection_active = active
	_canvas.set_temporary_selection_active(active)
	_clear_map_selection()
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


func _set_ctrl_node_eraser_active(active: bool) -> void:
	if _ctrl_node_eraser_active == active or _canvas == null:
		return
	_ctrl_node_eraser_active = active
	if active:
		_clear_map_selection()
	if active:
		_ctrl_node_eraser_previous_status = _selection_label.text
		_set_all_palette_buttons_unpressed()
		_node_eraser_button.button_pressed = true
		_selection_label.text = tr(&"DEV_MAP_EDITOR_NODE_ERASER_SELECTED")
		_canvas.set_node_eraser_preview()
		return
	_restore_palette_button_selection()
	if _pending_room_connection_room_id.is_empty() \
		and _pending_marker_direction_position == Vector2i(-1, -1):
		_selection_label.text = _ctrl_node_eraser_previous_status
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
	if _node_eraser_button != null:
		_node_eraser_button.button_pressed = false
	if _selection_button != null:
		_selection_button.button_pressed = false


func _restore_palette_button_selection() -> void:
	_set_all_palette_buttons_unpressed()
	if not _has_palette_selection:
		return
	match _active_palette_tool:
		PaletteTool.NODE_ERASER:
			_node_eraser_button.button_pressed = true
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


func _refresh_objective_palette_availability() -> void:
	if _document == null:
		return
	for button in _node_kind_buttons:
		var kind := button.get_kind()
		if not DungeonMapGraphNodeKind.is_objective_room(kind):
			continue
		button.disabled = _document.get_node_by_kind(kind) != null
		if button.disabled:
			button.button_pressed = false
			if _selected_kind == kind:
				_has_palette_selection = false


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
	if _editor_mode != EditorMode.PATH:
		_canvas.clear_hover_preview()
		return
	if _ctrl_node_eraser_active:
		_canvas.set_node_eraser_preview()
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
	if _active_palette_tool == PaletteTool.NODE_ERASER:
		_canvas.set_node_eraser_preview()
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
