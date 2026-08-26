class_name DungeonExcavationMask
extends RefCounted

var _size: Vector2i
var _pixels_per_cell: int
var _pixels: PackedByteArray


func _init(
	size: Vector2i = Vector2i.ZERO,
	pixels_per_cell: int = 1,
	pixels: PackedByteArray = PackedByteArray()
) -> void:
	_size = size
	_pixels_per_cell = maxi(1, pixels_per_cell)
	_pixels = pixels


func get_size() -> Vector2i:
	return _size


func get_pixels_per_cell() -> int:
	return _pixels_per_cell


## Returns a copy suitable for creating a GPU mask texture on the main thread.
func get_pixels_copy() -> PackedByteArray:
	return _pixels.duplicate()


func is_excavated(position: Vector2i) -> bool:
	if position.x < 0 or position.y < 0 or position.x >= _size.x or position.y >= _size.y:
		return false
	var index := position.y * _size.x + position.x
	return index >= 0 and index < _pixels.size() and _pixels[index] != 0
