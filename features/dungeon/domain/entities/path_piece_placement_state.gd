class_name PathPiecePlacementState
extends RefCounted

var _grid_position: Vector2i
var _definition: PathPieceDefinition
var _editable: bool


func _init(grid_position: Vector2i, definition: PathPieceDefinition, editable: bool) -> void:
	assert(definition != null, "path piece definition is required")
	_grid_position = grid_position
	_definition = definition
	_editable = editable


func get_grid_position() -> Vector2i:
	return _grid_position


func get_definition() -> PathPieceDefinition:
	return _definition


func is_editable() -> bool:
	return _editable


func replace_definition(definition: PathPieceDefinition) -> void:
	assert(_editable, "fixed path piece cannot be replaced")
	assert(definition != null, "path piece definition is required")
	_definition = definition
