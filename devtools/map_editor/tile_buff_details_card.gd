class_name TileBuffDetailsCard
extends PanelContainer


func configure(
	definition: TileBuffVisualDefinition,
	display_text: String,
	source_text: String
) -> void:
	custom_minimum_size.y = 72.0
	tooltip_text = "%s\n%s" % [display_text, source_text]
	var row := HBoxContainer.new()
	var preview := TileBuffVisualPreview.new()
	preview.configure(definition)
	row.add_child(preview)
	var text_column := VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lines := display_text.split("\n", true, 1)
	var effect_label := Label.new()
	effect_label.text = lines[0]
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect_label.add_theme_font_size_override("font_size", 14)
	text_column.add_child(effect_label)
	var metadata_label := Label.new()
	metadata_label.text = lines[1] if lines.size() > 1 else ""
	metadata_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	metadata_label.modulate = Color(0.78, 0.8, 0.82)
	metadata_label.add_theme_font_size_override("font_size", 11)
	text_column.add_child(metadata_label)
	var source_label := Label.new()
	source_label.text = source_text
	source_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source_label.modulate = Color(0.42, 0.82, 0.96)
	source_label.add_theme_font_size_override("font_size", 11)
	text_column.add_child(source_label)
	row.add_child(text_column)
	add_child(row)
