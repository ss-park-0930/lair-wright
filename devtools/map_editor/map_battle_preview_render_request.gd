class_name MapBattlePreviewRenderRequest
extends RefCounted

var signature: StringName
var geometry: DungeonExcavationGeometry
var theme: DungeonVisualThemeDefinition


func _init(
	request_signature: StringName = &"",
	request_geometry: DungeonExcavationGeometry = null,
	request_theme: DungeonVisualThemeDefinition = null
) -> void:
	signature = request_signature
	geometry = request_geometry
	theme = request_theme
