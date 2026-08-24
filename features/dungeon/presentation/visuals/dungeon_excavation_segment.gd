class_name DungeonExcavationSegment
extends RefCounted

var _start: Vector2
var _end: Vector2
var _width_in_cells: float


func _init(
	start: Vector2 = Vector2.ZERO,
	end: Vector2 = Vector2.ZERO,
	width_in_cells: float = 0.5
) -> void:
	_start = start
	_end = end
	_width_in_cells = maxf(0.01, width_in_cells)


func get_start() -> Vector2:
	return _start


func get_end() -> Vector2:
	return _end


func get_width_in_cells() -> float:
	return _width_in_cells
