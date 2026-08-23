class_name DungeonMapGraphDocument
extends Resource

@export var map_id: StringName = &"stage.new_map"
@export var display_name_key: StringName = &"STAGE_NEW_MAP_NAME"
@export var grid_size: Vector2i = Vector2i(24, 15)
@export var unlock_point_cost: int = 0
@export var allows_random_start: bool = false
@export var modifier_ids: Array[StringName] = []
@export var dedicated_facility_zone: Rect2i = Rect2i()
@export var nodes: Array[DungeonMapGraphNodeDocument] = []
@export var edges: Array[DungeonMapGraphEdgeDocument] = []
@export var room_passage_suppressions: Array[RoomPassageSuppressionDocument] = []


func get_node_at(grid_position: Vector2i) -> DungeonMapGraphNodeDocument:
	for node in nodes:
		if node.grid_position == grid_position:
			return node
	return null


func get_nodes_at(grid_position: Vector2i) -> Array[DungeonMapGraphNodeDocument]:
	var result: Array[DungeonMapGraphNodeDocument] = []
	for node in nodes:
		if node.grid_position == grid_position:
			result.append(node)
	return result


func get_node_by_id(node_id: StringName) -> DungeonMapGraphNodeDocument:
	for node in nodes:
		if node.id == node_id:
			return node
	return null


func get_path_node_at(grid_position: Vector2i) -> DungeonMapGraphNodeDocument:
	for node in nodes:
		if node.grid_position == grid_position and DungeonMapGraphNodeKind.is_path_node(node.kind):
			return node
	return null


func get_room_node_at(grid_position: Vector2i) -> DungeonMapGraphNodeDocument:
	for node in nodes:
		if node.grid_position == grid_position and node.kind == DungeonMapGraphNodeKind.Value.ROOM:
			return node
	return null


func get_facility_node_at(grid_position: Vector2i) -> DungeonMapGraphNodeDocument:
	for node in nodes:
		if node.grid_position == grid_position and node.kind == DungeonMapGraphNodeKind.Value.FACILITY:
			return node
	return null


func get_path_marker_at(grid_position: Vector2i) -> DungeonMapGraphNodeDocument:
	for node in nodes:
		if node.grid_position == grid_position and DungeonMapGraphNodeKind.is_path_marker(node.kind):
			return node
	return null


func remove_node_at(grid_position: Vector2i) -> void:
	for index in range(nodes.size() - 1, -1, -1):
		if nodes[index].grid_position == grid_position:
			nodes.remove_at(index)


func remove_node(node: DungeonMapGraphNodeDocument) -> void:
	var index := nodes.find(node)
	if index >= 0:
		nodes.remove_at(index)


func duplicate_document() -> DungeonMapGraphDocument:
	var result := DungeonMapGraphDocument.new()
	result.map_id = map_id
	result.display_name_key = display_name_key
	result.grid_size = grid_size
	result.unlock_point_cost = unlock_point_cost
	result.allows_random_start = allows_random_start
	result.modifier_ids = modifier_ids.duplicate()
	result.dedicated_facility_zone = dedicated_facility_zone
	for node in nodes:
		result.nodes.append(node.duplicate_document())
	for edge in edges:
		result.edges.append(edge.duplicate_document())
	for suppression in room_passage_suppressions:
		result.room_passage_suppressions.append(suppression.duplicate_document())
	return result
