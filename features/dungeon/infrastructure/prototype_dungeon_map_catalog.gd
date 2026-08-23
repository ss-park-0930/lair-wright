class_name PrototypeDungeonMapCatalog
extends DungeonMapCatalog

const FIRST_MAP_ID := &"stage.split_cavern"

var _definitions: Array[DungeonMapDefinition]


func _init() -> void:
	_definitions = [_create_split_cavern()]


func has_definition(map_id: StringName) -> bool:
	for definition in _definitions:
		if definition.get_id() == map_id:
			return true
	return false


func get_definition(map_id: StringName) -> DungeonMapDefinition:
	for definition in _definitions:
		if definition.get_id() == map_id:
			return definition
	return null


func _create_split_cavern() -> DungeonMapDefinition:
	var nodes: Array[Vector2i] = [
		Vector2i(0, 7),
		Vector2i(3, 7),
		Vector2i(3, 3),
		Vector2i(3, 11),
		Vector2i(8, 3),
		Vector2i(8, 7),
		Vector2i(8, 11),
		Vector2i(14, 3),
		Vector2i(14, 7),
		Vector2i(14, 11),
		Vector2i(18, 7),
		Vector2i(18, 3),
		Vector2i(18, 11),
		Vector2i(21, 7),
		Vector2i(23, 7),
	]
	var edges: Array[Vector2i] = [
		Vector2i(0, 1),
		Vector2i(1, 2),
		Vector2i(1, 3),
		Vector2i(1, 5),
		Vector2i(2, 4),
		Vector2i(3, 6),
		Vector2i(4, 7),
		Vector2i(5, 8),
		Vector2i(6, 9),
		Vector2i(7, 11),
		Vector2i(8, 10),
		Vector2i(9, 12),
		Vector2i(11, 10),
		Vector2i(12, 10),
		Vector2i(10, 13),
		Vector2i(13, 14),
	]
	var room_slots: Array[RoomSlotDefinition] = [
		RoomSlotDefinition.new(&"junction", &"ROOM_JUNCTION", 1, false, PackedInt32Array([1, 3, 5]), 3),
		RoomSlotDefinition.new(&"upper_gate", &"ROOM_UPPER_CAVE", 2, false, PackedInt32Array([1, 3, 5]), 3),
		RoomSlotDefinition.new(&"lower_gate", &"ROOM_LOWER_CAVE", 3, false, PackedInt32Array([1, 3, 5]), 3),
		RoomSlotDefinition.new(&"central_chamber", &"ROOM_CENTRAL_CHAMBER", 5, false, PackedInt32Array([3, 5]), 5),
		RoomSlotDefinition.new(&"deep_gallery", &"ROOM_DEEP_GALLERY", 8, false, PackedInt32Array([1, 3, 5]), 3),
		RoomSlotDefinition.new(&"convergence", &"ROOM_MERGE", 10, true, PackedInt32Array([3, 5]), 5),
	]
	var facility_slots: Array[FacilitySlotDefinition] = [
		FacilitySlotDefinition.new(&"north_inner", &"FACILITY_SLOT_NORTH_INNER", Vector2i(10, 1)),
		FacilitySlotDefinition.new(&"south_inner", &"FACILITY_SLOT_SOUTH_INNER", Vector2i(10, 13)),
		FacilitySlotDefinition.new(&"north_deep", &"FACILITY_SLOT_NORTH_DEEP", Vector2i(16, 1)),
		FacilitySlotDefinition.new(&"south_deep", &"FACILITY_SLOT_SOUTH_DEEP", Vector2i(16, 13)),
	]
	var routes: Array[DungeonRouteDefinition] = [
		DungeonRouteDefinition.new(
			&"upper",
			&"ROUTE_UPPER",
			PackedInt32Array([0, 1, 2, 4, 7, 11, 10, 13, 14])
		),
		DungeonRouteDefinition.new(
			&"central",
			&"ROUTE_CENTRAL",
			PackedInt32Array([0, 1, 5, 8, 10, 13, 14])
		),
		DungeonRouteDefinition.new(
			&"lower",
			&"ROUTE_LOWER",
			PackedInt32Array([0, 1, 3, 6, 9, 12, 10, 13, 14])
		),
	]
	return DungeonMapDefinition.new(
		FIRST_MAP_ID,
		&"STAGE_SPLIT_APPROACH_NAME",
		Vector2i(24, 15),
		nodes,
		edges,
		PackedInt32Array([0]),
		13,
		14,
		room_slots,
		facility_slots,
		routes
	)
