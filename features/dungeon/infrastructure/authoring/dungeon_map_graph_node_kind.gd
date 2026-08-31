class_name DungeonMapGraphNodeKind
extends RefCounted

enum Value {
	PATH,
	ENTRANCE,
	HERO_GUARD,
	NEST,
	ROOM,
	FACILITY,
}


static func is_path_node(kind: Value) -> bool:
	return kind == Value.PATH


static func is_path_marker(kind: Value) -> bool:
	return kind in [Value.ENTRANCE, Value.HERO_GUARD, Value.NEST]


static func is_objective_room(kind: Value) -> bool:
	return kind in [Value.HERO_GUARD, Value.NEST]


static func is_room_node(kind: Value) -> bool:
	return kind == Value.ROOM or is_objective_room(kind)
