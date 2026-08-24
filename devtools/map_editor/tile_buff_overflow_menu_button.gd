class_name TileBuffOverflowMenuButton
extends MenuButton

signal remove_requested
signal edit_requested

const EDIT_ITEM_ID := 1
const REMOVE_ITEM_ID := 2


func configure(
	tooltip: String,
	edit_label: String,
	remove_label: String,
	can_edit: bool
) -> void:
	text = ""
	tooltip_text = tooltip
	custom_minimum_size = Vector2(34.0, 32.0)
	var popup := get_popup()
	popup.clear()
	popup.add_item(edit_label, EDIT_ITEM_ID)
	popup.set_item_disabled(popup.get_item_index(EDIT_ITEM_ID), not can_edit)
	popup.add_item(remove_label, REMOVE_ITEM_ID)
	if not popup.id_pressed.is_connected(_on_popup_id_pressed):
		popup.id_pressed.connect(_on_popup_id_pressed)
	queue_redraw()


func _draw() -> void:
	var color := Color(0.86, 0.86, 0.82, 0.94)
	var center := size * 0.5
	for offset_y in [-6.0, 0.0, 6.0]:
		draw_circle(center + Vector2(0.0, offset_y), 1.8, color)


func _on_popup_id_pressed(item_id: int) -> void:
	match item_id:
		EDIT_ITEM_ID:
			edit_requested.emit()
		REMOVE_ITEM_ID:
			remove_requested.emit()
