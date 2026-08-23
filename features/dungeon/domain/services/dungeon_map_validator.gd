class_name DungeonMapValidator
extends RefCounted

const ERROR_NODE_OUT_OF_BOUNDS := &"node_out_of_bounds"
const ERROR_EDGE_NODE_INVALID := &"edge_node_invalid"
const ERROR_EDGE_NOT_ORTHOGONAL := &"edge_not_orthogonal"
const ERROR_ENTRANCE_INVALID := &"entrance_invalid"
const ERROR_HERO_GUARD_INVALID := &"hero_guard_invalid"
const ERROR_NEST_INVALID := &"nest_invalid"
const ERROR_HERO_GUARD_UNREACHABLE := &"hero_guard_unreachable"
const ERROR_NEST_BYPASSES_HERO := &"nest_bypasses_hero"
const ERROR_ROOM_SLOT_INVALID := &"room_slot_invalid"
const ERROR_ROOM_SLOT_DUPLICATED := &"room_slot_duplicated"
const ERROR_FACILITY_SLOT_INVALID := &"facility_slot_invalid"
const ERROR_ROUTE_INVALID := &"route_invalid"


func validate(definition: DungeonMapDefinition) -> DungeonMapValidationResult:
	var errors: Array[StringName] = []
	if definition == null:
		errors.append(ERROR_NODE_OUT_OF_BOUNDS)
		return DungeonMapValidationResult.new(errors)

	var nodes := definition.get_graph_nodes()
	var edges := definition.get_graph_edges()
	var grid_size := definition.get_grid_size()
	for position in nodes:
		if not _is_in_grid(position, grid_size):
			_append_unique(errors, ERROR_NODE_OUT_OF_BOUNDS)

	for edge in edges:
		if not _is_valid_node(edge.x, nodes.size()) or not _is_valid_node(edge.y, nodes.size()):
			_append_unique(errors, ERROR_EDGE_NODE_INVALID)
			continue
		var from_position := nodes[edge.x]
		var to_position := nodes[edge.y]
		if from_position.x != to_position.x and from_position.y != to_position.y:
			_append_unique(errors, ERROR_EDGE_NOT_ORTHOGONAL)

	var entrances := definition.get_entrance_nodes()
	if entrances.is_empty():
		_append_unique(errors, ERROR_ENTRANCE_INVALID)
	for entrance in entrances:
		if not _is_valid_node(entrance, nodes.size()):
			_append_unique(errors, ERROR_ENTRANCE_INVALID)

	var hero_guard := definition.get_hero_guard_node()
	var nest := definition.get_nest_node()
	if not _is_valid_node(hero_guard, nodes.size()):
		_append_unique(errors, ERROR_HERO_GUARD_INVALID)
	if not _is_valid_node(nest, nodes.size()):
		_append_unique(errors, ERROR_NEST_INVALID)

	if _is_valid_node(hero_guard, nodes.size()) and _is_valid_node(nest, nodes.size()):
		for entrance in entrances:
			if not _is_valid_node(entrance, nodes.size()):
				continue
			if not _has_path(entrance, hero_guard, edges, -1, nodes.size()):
				_append_unique(errors, ERROR_HERO_GUARD_UNREACHABLE)
			if _has_path(entrance, nest, edges, hero_guard, nodes.size()):
				_append_unique(errors, ERROR_NEST_BYPASSES_HERO)

	_validate_room_slots(definition, nodes.size(), errors)
	_validate_facility_slots(definition, grid_size, nodes, errors)
	_validate_routes(definition, edges, nodes.size(), errors)
	return DungeonMapValidationResult.new(errors)


func _validate_room_slots(
	definition: DungeonMapDefinition,
	node_count: int,
	errors: Array[StringName]
) -> void:
	var occupied_nodes := PackedInt32Array()
	for slot in definition.get_room_slots():
		var node_index := slot.get_node_index()
		if not _is_valid_node(node_index, node_count) \
			or node_index == definition.get_hero_guard_node() \
			or node_index == definition.get_nest_node() \
			or node_index in definition.get_entrance_nodes():
			_append_unique(errors, ERROR_ROOM_SLOT_INVALID)
		if node_index in occupied_nodes:
			_append_unique(errors, ERROR_ROOM_SLOT_DUPLICATED)
		occupied_nodes.append(node_index)


func _validate_facility_slots(
	definition: DungeonMapDefinition,
	grid_size: Vector2i,
	nodes: Array[Vector2i],
	errors: Array[StringName]
) -> void:
	var occupied_positions: Array[Vector2i] = []
	for slot in definition.get_facility_slots():
		var position := slot.get_grid_position()
		if not _is_in_grid(position, grid_size) or position in nodes or position in occupied_positions:
			_append_unique(errors, ERROR_FACILITY_SLOT_INVALID)
		occupied_positions.append(position)


func _validate_routes(
	definition: DungeonMapDefinition,
	edges: Array[Vector2i],
	node_count: int,
	errors: Array[StringName]
) -> void:
	for route in definition.get_routes():
		var route_nodes := route.get_node_indices()
		if route_nodes.is_empty() \
			or route_nodes[0] not in definition.get_entrance_nodes() \
			or route_nodes[route_nodes.size() - 1] != definition.get_nest_node() \
			or definition.get_hero_guard_node() not in route_nodes:
			_append_unique(errors, ERROR_ROUTE_INVALID)
			continue
		for index in range(route_nodes.size() - 1):
			var from_node := route_nodes[index]
			var to_node := route_nodes[index + 1]
			if not _is_valid_node(from_node, node_count) \
				or not _is_valid_node(to_node, node_count) \
				or not _has_edge(from_node, to_node, edges):
				_append_unique(errors, ERROR_ROUTE_INVALID)


func _has_path(
	start: int,
	target: int,
	edges: Array[Vector2i],
	excluded_node: int,
	node_count: int
) -> bool:
	if start == excluded_node or target == excluded_node:
		return false
	var visited := PackedByteArray()
	visited.resize(node_count)
	var queue := PackedInt32Array([start])
	visited[start] = 1
	var cursor := 0
	while cursor < queue.size():
		var current := queue[cursor]
		cursor += 1
		if current == target:
			return true
		for edge in edges:
			var neighbor := -1
			if edge.x == current:
				neighbor = edge.y
			elif edge.y == current:
				neighbor = edge.x
			if neighbor < 0 or neighbor == excluded_node or visited[neighbor] == 1:
				continue
			visited[neighbor] = 1
			queue.append(neighbor)
	return false


func _has_edge(from_node: int, to_node: int, edges: Array[Vector2i]) -> bool:
	for edge in edges:
		if (edge.x == from_node and edge.y == to_node) \
			or (edge.x == to_node and edge.y == from_node):
			return true
	return false


func _is_in_grid(position: Vector2i, grid_size: Vector2i) -> bool:
	return position.x >= 0 and position.y >= 0 \
		and position.x < grid_size.x and position.y < grid_size.y


func _is_valid_node(node_index: int, node_count: int) -> bool:
	return node_index >= 0 and node_index < node_count


func _append_unique(errors: Array[StringName], error_code: StringName) -> void:
	if error_code not in errors:
		errors.append(error_code)
