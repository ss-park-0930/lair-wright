class_name DungeonMapDefinition
extends Resource

var _id: StringName
var _display_name_key: StringName
var _grid_size: Vector2i
var _graph_nodes: Array[Vector2i]
var _graph_edges: Array[Vector2i]
var _entrance_nodes: PackedInt32Array
var _hero_guard_node: int
var _nest_node: int
var _room_slots: Array[RoomSlotDefinition]
var _facility_slots: Array[FacilitySlotDefinition]
var _routes: Array[DungeonRouteDefinition]


func _init(
	id: StringName,
	display_name_key: StringName,
	grid_size: Vector2i,
	graph_nodes: Array[Vector2i],
	graph_edges: Array[Vector2i],
	entrance_nodes: PackedInt32Array,
	hero_guard_node: int,
	nest_node: int,
	room_slots: Array[RoomSlotDefinition],
	facility_slots: Array[FacilitySlotDefinition],
	routes: Array[DungeonRouteDefinition]
) -> void:
	assert(not id.is_empty(), "map id is required")
	assert(not display_name_key.is_empty(), "map display name key is required")
	assert(grid_size.x > 1 and grid_size.y > 1, "map grid must be at least 2 by 2")
	_id = id
	_display_name_key = display_name_key
	_grid_size = grid_size
	_graph_nodes = graph_nodes.duplicate()
	_graph_edges = graph_edges.duplicate()
	_entrance_nodes = entrance_nodes.duplicate()
	_hero_guard_node = hero_guard_node
	_nest_node = nest_node
	_room_slots = room_slots.duplicate()
	_facility_slots = facility_slots.duplicate()
	_routes = routes.duplicate()


func get_id() -> StringName:
	return _id


func get_display_name_key() -> StringName:
	return _display_name_key


func get_grid_size() -> Vector2i:
	return _grid_size


func get_graph_nodes() -> Array[Vector2i]:
	return _graph_nodes.duplicate()


func get_graph_edges() -> Array[Vector2i]:
	return _graph_edges.duplicate()


func get_entrance_nodes() -> PackedInt32Array:
	return _entrance_nodes.duplicate()


func get_hero_guard_node() -> int:
	return _hero_guard_node


func get_nest_node() -> int:
	return _nest_node


func get_room_slots() -> Array[RoomSlotDefinition]:
	return _room_slots.duplicate()


func get_facility_slots() -> Array[FacilitySlotDefinition]:
	return _facility_slots.duplicate()


func get_routes() -> Array[DungeonRouteDefinition]:
	return _routes.duplicate()


func get_route(route_id: StringName) -> DungeonRouteDefinition:
	for route in _routes:
		if route.get_id() == route_id:
			return route
	return null
