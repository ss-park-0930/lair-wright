class_name PathDirection
extends RefCounted

enum Value {
	NORTH = 1,
	NORTH_EAST = 2,
	EAST = 4,
	SOUTH_EAST = 8,
	SOUTH = 16,
	SOUTH_WEST = 32,
	WEST = 64,
	NORTH_WEST = 128,
}

const ALL_MASK := 255


static func is_valid(direction: int) -> bool:
	return direction in get_all_values()


static func get_all_values() -> PackedInt32Array:
	return PackedInt32Array([
		Value.NORTH,
		Value.NORTH_EAST,
		Value.EAST,
		Value.SOUTH_EAST,
		Value.SOUTH,
		Value.SOUTH_WEST,
		Value.WEST,
		Value.NORTH_WEST,
	])


static func get_offset(direction: int) -> Vector2i:
	match direction:
		Value.NORTH:
			return Vector2i.UP
		Value.NORTH_EAST:
			return Vector2i(1, -1)
		Value.EAST:
			return Vector2i.RIGHT
		Value.SOUTH_EAST:
			return Vector2i(1, 1)
		Value.SOUTH:
			return Vector2i.DOWN
		Value.SOUTH_WEST:
			return Vector2i(-1, 1)
		Value.WEST:
			return Vector2i.LEFT
		Value.NORTH_WEST:
			return Vector2i(-1, -1)
	return Vector2i.ZERO


static func get_opposite(direction: int) -> int:
	match direction:
		Value.NORTH:
			return Value.SOUTH
		Value.NORTH_EAST:
			return Value.SOUTH_WEST
		Value.EAST:
			return Value.WEST
		Value.SOUTH_EAST:
			return Value.NORTH_WEST
		Value.SOUTH:
			return Value.NORTH
		Value.SOUTH_WEST:
			return Value.NORTH_EAST
		Value.WEST:
			return Value.EAST
		Value.NORTH_WEST:
			return Value.SOUTH_EAST
	return 0
