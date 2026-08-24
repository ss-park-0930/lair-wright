class_name MapEditorPaletteStyle
extends RefCounted

const SELECTED_BORDER_COLOR := Color("55d7f2")
const SELECTED_BACKGROUND_COLOR := Color("29434b")


## Gives every map-editor palette button the same unmistakable selected outline.
static func apply(button: Button) -> void:
	if button == null:
		return
	var selected_style := StyleBoxFlat.new()
	selected_style.bg_color = SELECTED_BACKGROUND_COLOR
	selected_style.border_color = SELECTED_BORDER_COLOR
	selected_style.set_border_width_all(3)
	selected_style.set_corner_radius_all(5)
	selected_style.content_margin_left = 4.0
	selected_style.content_margin_top = 4.0
	selected_style.content_margin_right = 4.0
	selected_style.content_margin_bottom = 4.0
	button.add_theme_stylebox_override("pressed", selected_style)
	button.add_theme_stylebox_override("hover_pressed", selected_style.duplicate())
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
