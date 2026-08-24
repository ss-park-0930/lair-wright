@abstract
class_name DungeonVisualThemeCatalog
extends RefCounted


@abstract func get_default_definition() -> DungeonVisualThemeDefinition


@abstract func get_definitions() -> Array[DungeonVisualThemeDefinition]


@abstract func get_definition(theme_id: StringName) -> DungeonVisualThemeDefinition
