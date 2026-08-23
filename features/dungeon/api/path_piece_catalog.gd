@abstract
class_name PathPieceCatalog
extends RefCounted


@abstract
func has_definition(piece_id: StringName) -> bool


@abstract
func get_definition(piece_id: StringName) -> PathPieceDefinition


@abstract
func get_all_definitions() -> Array[PathPieceDefinition]


@abstract
func get_palette_definitions() -> Array[PathPieceDefinition]


@abstract
func get_definition_by_connection_mask(connection_mask: int) -> PathPieceDefinition
