class_name DungeonDefinitionPreviewGeometryBuilder
extends RefCounted


## Builds preview excavation from the same nodes and edges used by route definitions.
func build(
	definition: DungeonMapDefinition,
	corridor_width_in_cells: float
) -> DungeonExcavationGeometry:
	if definition == null:
		return DungeonExcavationGeometry.new()
	var geometry := DungeonExcavationGeometry.new(definition.get_grid_size())
	var graph_nodes := definition.get_graph_nodes()
	var width := maxf(0.1, corridor_width_in_cells)
	for edge in definition.get_graph_edges():
		if edge.x < 0 or edge.y < 0 \
			or edge.x >= graph_nodes.size() or edge.y >= graph_nodes.size():
			continue
		geometry.add_segment(
			Vector2(graph_nodes[edge.x]) + Vector2.ONE * 0.5,
			Vector2(graph_nodes[edge.y]) + Vector2.ONE * 0.5,
			width
		)
	for room in definition.get_room_slots():
		var node_index := room.get_node_index()
		if node_index < 0 or node_index >= graph_nodes.size():
			continue
		var side_in_cells := float(RoomFootprint.get_side_in_subcells(
			room.get_default_capacity()
		)) / float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
		var room_size := Vector2.ONE * side_in_cells
		var center := Vector2(graph_nodes[node_index]) + Vector2.ONE * 0.5
		var logical_rect := Rect2(center - room_size * 0.5, room_size)
		geometry.add_room(DungeonBattleRoomFootprint.create_visual_rect(
			logical_rect,
			definition.get_grid_size()
		))
	return geometry
