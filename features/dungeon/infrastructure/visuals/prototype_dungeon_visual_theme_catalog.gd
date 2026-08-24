class_name PrototypeDungeonVisualThemeCatalog
extends DungeonVisualThemeCatalog

const FIRE_DRAGON_LAVA_CAVERN_ID := &"dungeon_theme.fire_dragon_lava_cavern"
const THEME_DIRECTORY := "res://content/dungeon/visual_themes"

var _definitions: Array[DungeonVisualThemeDefinition] = []


func _init() -> void:
	_load_definitions()


func get_default_definition() -> DungeonVisualThemeDefinition:
	var fire_theme := get_definition(FIRE_DRAGON_LAVA_CAVERN_ID)
	if fire_theme != null:
		return fire_theme
	return _definitions[0] if not _definitions.is_empty() else null


func get_definitions() -> Array[DungeonVisualThemeDefinition]:
	return _definitions.duplicate()


func get_definition(theme_id: StringName) -> DungeonVisualThemeDefinition:
	for definition in _definitions:
		if definition.get_id() == theme_id:
			return definition
	return null


func _load_definitions() -> void:
	var directory := DirAccess.open(THEME_DIRECTORY)
	if directory == null:
		return
	var file_names := directory.get_files()
	file_names.sort()
	for file_name in file_names:
		if file_name.get_extension() != "tres":
			continue
		var resource_path := "%s/%s" % [THEME_DIRECTORY, file_name]
		var definition := ResourceLoader.load(resource_path) as DungeonVisualThemeDefinition
		if definition == null or not definition.is_valid():
			continue
		if get_definition(definition.get_id()) == null:
			_definitions.append(definition)
