class_name MapTileMovePayload
extends RefCounted

var _source_positions: Array[Vector2i]
var _anchor_position: Vector2i


func _init(source_positions: Array[Vector2i], anchor_position: Vector2i) -> void:
	assert(not source_positions.is_empty(), "tile move requires at least one source position")
	assert(anchor_position in source_positions, "tile move anchor must be selected")
	_source_positions = source_positions.duplicate()
	_anchor_position = anchor_position


func get_source_positions() -> Array[Vector2i]:
	return _source_positions.duplicate()


func get_anchor_position() -> Vector2i:
	return _anchor_position
