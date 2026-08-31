class_name UnitLocationState
extends RefCounted

var _kind: UnitLocationKind.Type
var _map_position: Vector2
var _room_id: StringName
var _route_id: StringName
var _route_distance: float


func _init(
	initial_kind: UnitLocationKind.Type = UnitLocationKind.Type.OUTSIDE,
	initial_position: Vector2 = Vector2.ZERO
) -> void:
	_kind = initial_kind
	_map_position = initial_position


func get_kind() -> UnitLocationKind.Type:
	return _kind


func get_map_position() -> Vector2:
	return _map_position


func get_room_id() -> StringName:
	return _room_id


func get_route_id() -> StringName:
	return _route_id


func get_route_distance() -> float:
	return _route_distance


func place_in_room(room_id: StringName, map_position: Vector2) -> void:
	assert(not room_id.is_empty(), "room id is required")
	_kind = UnitLocationKind.Type.ROOM
	_map_position = map_position
	_room_id = room_id
	_clear_route()


func place_on_path(
	route_id: StringName,
	route_distance: float,
	map_position: Vector2
) -> void:
	assert(not route_id.is_empty(), "route id is required")
	assert(route_distance >= 0.0, "route distance must not be negative")
	_kind = UnitLocationKind.Type.PATH
	_map_position = map_position
	_room_id = &""
	_route_id = route_id
	_route_distance = route_distance


func place_at_guard_point(map_position: Vector2) -> void:
	_kind = UnitLocationKind.Type.GUARD_POINT
	_map_position = map_position
	_room_id = &""
	_clear_route()


func move_along_path(route_distance: float, map_position: Vector2) -> void:
	assert(_kind == UnitLocationKind.Type.PATH, "unit must be on a path")
	assert(route_distance >= _route_distance, "route distance must not move backward")
	_route_distance = route_distance
	_map_position = map_position


func move_to_reserve() -> void:
	_kind = UnitLocationKind.Type.RESERVE
	_map_position = Vector2.ZERO
	_room_id = &""
	_clear_route()


func move_outside() -> void:
	_kind = UnitLocationKind.Type.OUTSIDE
	_map_position = Vector2.ZERO
	_room_id = &""
	_clear_route()


func _clear_route() -> void:
	_route_id = &""
	_route_distance = 0.0
