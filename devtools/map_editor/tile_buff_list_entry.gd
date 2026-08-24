class_name TileBuffListEntry
extends VBoxContainer

signal buff_selected(buff_id: StringName)
signal buff_visibility_changed(buff_id: StringName, visible_on_map: bool)
signal buff_edit_requested(buff_id: StringName)
signal buff_remove_requested(buff_id: StringName)

var _buff_id: StringName = &""
var _select_button: Button
var _visibility_button: TileBuffVisibilityButton
var _application_rate_label: Label
var _overflow_button: TileBuffOverflowMenuButton


func configure(
	definition: TileBuffVisualDefinition,
	display_name: String,
	application_rate_text: String,
	visible_on_map: bool,
	visibility_tooltip: String,
	menu_tooltip: String,
	edit_label: String,
	remove_label: String
) -> void:
	_buff_id = definition.buff_id
	var summary_row := HBoxContainer.new()
	var preview := TileBuffVisualPreview.new()
	preview.configure(definition)
	summary_row.add_child(preview)
	_select_button = Button.new()
	_select_button.toggle_mode = true
	MapEditorPaletteStyle.apply(_select_button)
	_select_button.text = display_name
	_select_button.tooltip_text = display_name
	_select_button.clip_text = true
	_select_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_select_button.custom_minimum_size.y = 48.0
	_select_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_button.pressed.connect(func() -> void: buff_selected.emit(_buff_id))
	summary_row.add_child(_select_button)
	add_child(summary_row)
	var action_row := HBoxContainer.new()
	_application_rate_label = Label.new()
	_application_rate_label.text = application_rate_text
	_application_rate_label.tooltip_text = application_rate_text
	_application_rate_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_application_rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action_row.add_child(_application_rate_label)
	_visibility_button = TileBuffVisibilityButton.new()
	_visibility_button.tooltip_text = visibility_tooltip
	_visibility_button.button_pressed = visible_on_map
	_visibility_button.toggled.connect(
		func(visible: bool) -> void: buff_visibility_changed.emit(_buff_id, visible)
	)
	action_row.add_child(_visibility_button)
	_overflow_button = TileBuffOverflowMenuButton.new()
	var can_edit := TileBuffAuthoringDefinition.from_buff_id(_buff_id) != null
	_overflow_button.configure(menu_tooltip, edit_label, remove_label, can_edit)
	_overflow_button.edit_requested.connect(
		func() -> void: buff_edit_requested.emit(_buff_id)
	)
	_overflow_button.remove_requested.connect(
		func() -> void: buff_remove_requested.emit(_buff_id)
	)
	action_row.add_child(_overflow_button)
	add_child(action_row)


func get_buff_id() -> StringName:
	return _buff_id


func set_selected(selected: bool) -> void:
	if _select_button != null:
		_select_button.set_pressed_no_signal(selected)


func get_application_rate_text() -> String:
	return _application_rate_label.text if _application_rate_label != null else ""
