class_name RoomPassageLimitPolicy
extends RefCounted

const MAX_PASSAGE_COUNT := 4

var _room_adjacency_policy: RoomAdjacencyPolicy


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_room_adjacency_policy = RoomAdjacencyPolicy.new(path_piece_catalog)


## Returns whether the room has at most four unique authored or adjacent passages.
func is_within_limit(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument
) -> bool:
	return get_passage_directions(document, room).size() <= MAX_PASSAGE_COUNT


## Returns whether every room in the document satisfies the shared passage limit.
func are_all_rooms_within_limit(document: DungeonMapGraphDocument) -> bool:
	if document == null:
		return false
	for room in document.nodes:
		if room.kind == DungeonMapGraphNodeKind.Value.ROOM \
			and not is_within_limit(document, room):
			return false
	return true


## Returns whether a passage in this direction can be retained or newly added.
func can_add_passage(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument,
	port_direction: int
) -> bool:
	if document == null or room == null or not PathDirection.is_valid(port_direction):
		return false
	var directions := get_passage_directions(document, room)
	return port_direction in directions or directions.size() < MAX_PASSAGE_COUNT


## Collects unique passage directions from explicit path links and adjacent rooms.
func get_passage_directions(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument
) -> PackedInt32Array:
	var result := PackedInt32Array()
	if document == null or room == null:
		return result
	for connection in room.room_entrance_connections:
		if connection.port_direction not in result:
			result.append(connection.port_direction)
	for direction in _room_adjacency_policy.get_connected_directions(document, room.id):
		if direction not in result:
			result.append(direction)
	return result
