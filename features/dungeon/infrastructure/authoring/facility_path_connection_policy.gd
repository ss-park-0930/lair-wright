class_name FacilityPathConnectionPolicy
extends RefCounted

var _path_piece_catalog: PathPieceCatalog


func _init(path_piece_catalog: PathPieceCatalog) -> void:
	assert(path_piece_catalog != null, "path piece catalog is required")
	_path_piece_catalog = path_piece_catalog


## Checks cell occupancy and, when requested by the facility definition, the map's dedicated zone.
func can_place_at(
	document: DungeonMapGraphDocument,
	facility_position: Vector2i,
	requires_dedicated_zone: bool = false
) -> bool:
	return document != null \
		and document.get_path_node_at(facility_position) == null \
		and (not requires_dedicated_zone or is_inside_dedicated_zone(
			document,
			facility_position
		))


## Reports whether a map cell belongs to the authored facility-only construction region.
func is_inside_dedicated_zone(
	document: DungeonMapGraphDocument,
	facility_position: Vector2i
) -> bool:
	return document != null \
		and document.dedicated_facility_zone.size.x > 0 \
		and document.dedicated_facility_zone.size.y > 0 \
		and document.dedicated_facility_zone.has_point(facility_position)


func is_active(document: DungeonMapGraphDocument, facility_position: Vector2i) -> bool:
	return can_place_at(document, facility_position) \
		and not get_connected_ports(document, facility_position).is_empty()


func requires_start_warning(document: DungeonMapGraphDocument) -> bool:
	return not get_inactive_facility_positions(document).is_empty()


func get_inactive_facility_positions(document: DungeonMapGraphDocument) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for node in document.nodes:
		if node.kind == DungeonMapGraphNodeKind.Value.FACILITY \
			and not is_active(document, node.grid_position):
			result.append(node.grid_position)
	return result


func get_connected_ports(
	document: DungeonMapGraphDocument,
	facility_position: Vector2i
) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for path_node in document.nodes:
		if not DungeonMapGraphNodeKind.is_path_node(path_node.kind):
			continue
		var definition := _path_piece_catalog.get_definition(path_node.path_piece_id)
		if definition == null or definition.is_blocker():
			continue
		for direction in definition.get_connections():
			if path_node.grid_position + PathDirection.get_offset(direction) != facility_position:
				continue
			result.append(Vector3i(
				path_node.grid_position.x,
				path_node.grid_position.y,
				direction
			))
	return result
