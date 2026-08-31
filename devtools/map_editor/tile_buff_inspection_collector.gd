class_name TileBuffInspectionCollector
extends RefCounted


func collect_for_cell(
	document: DungeonMapGraphDocument,
	grid_position: Vector2i
) -> Array[TileBuffInspectionItem]:
	var result: Array[TileBuffInspectionItem] = []
	if document == null:
		return result
	var tile_buff_set := document.get_tile_buff_set_at(grid_position)
	if tile_buff_set != null:
		_append_set(result, tile_buff_set)
	return result


func collect_for_room(
	document: DungeonMapGraphDocument,
	room: DungeonMapGraphNodeDocument
) -> Array[TileBuffInspectionItem]:
	var result: Array[TileBuffInspectionItem] = []
	if document == null or room == null \
		or not DungeonMapGraphNodeKind.is_room_node(room.kind):
		return result
	var room_anchor := RoomFootprint.resolve_anchor_subcell(
		room.grid_position,
		room.room_subcell_position
	)
	var room_rect := RoomFootprint.get_subcell_rect(room_anchor, room.room_capacity)
	for tile_buff_set in document.tile_buff_sets:
		var tile_rect := Rect2i(
			tile_buff_set.grid_position * RoomFootprint.SUBCELLS_PER_MAP_CELL,
			Vector2i.ONE * RoomFootprint.SUBCELLS_PER_MAP_CELL
		)
		if room_rect.intersects(tile_rect):
			_append_set(result, tile_buff_set)
	return result


func _append_set(
	items: Array[TileBuffInspectionItem],
	tile_buff_set: DungeonMapTileBuffSetDocument
) -> void:
	for buff in tile_buff_set.buffs:
		var item := _find_item(items, buff.buff_id)
		if item == null:
			item = TileBuffInspectionItem.new()
			item.buff_id = buff.buff_id
			item.buff_type = buff.buff_type
			items.append(item)
		item.source_tile_count += 1


func _find_item(
	items: Array[TileBuffInspectionItem],
	buff_id: StringName
) -> TileBuffInspectionItem:
	for item in items:
		if item.buff_id == buff_id:
			return item
	return null
