class_name DungeonExcavationMaskRasterizer
extends RefCounted

const ROOM_CORNER_RADIUS_IN_CELLS := 0.14
const EXCAVATED_PIXEL := 255
const BOUNDARY_OPENING_PIXEL := 160

func rasterize(
	geometry: DungeonExcavationGeometry,
	pixels_per_cell: int
) -> DungeonExcavationMask:
	if geometry == null:
		return DungeonExcavationMask.new()
	var resolution := maxi(1, pixels_per_cell)
	var pixel_size := geometry.get_map_size_in_cells() * resolution
	if pixel_size.x <= 0 or pixel_size.y <= 0:
		return DungeonExcavationMask.new()
	var pixels := PackedByteArray()
	pixels.resize(pixel_size.x * pixel_size.y)
	pixels.fill(0)
	for room in geometry.get_rooms():
		_rasterize_room(pixels, pixel_size, room, resolution)
	for segment in geometry.get_segments():
		_rasterize_segment(pixels, pixel_size, segment, resolution, EXCAVATED_PIXEL)
	for opening in geometry.get_boundary_openings():
		_rasterize_segment(pixels, pixel_size, opening, resolution, BOUNDARY_OPENING_PIXEL)
	return DungeonExcavationMask.new(pixel_size, resolution, pixels)


func _rasterize_room(
	pixels: PackedByteArray,
	pixel_size: Vector2i,
	room: Rect2,
	resolution: int
) -> void:
	var room_start := room.position * resolution
	var room_end := room.end * resolution
	var start_x := clampi(floori(room_start.x), 0, pixel_size.x)
	var start_y := clampi(floori(room_start.y), 0, pixel_size.y)
	var end_x := clampi(ceili(room_end.x), 0, pixel_size.x)
	var end_y := clampi(ceili(room_end.y), 0, pixel_size.y)
	var room_size := room_end - room_start
	var corner_radius := minf(
		float(resolution) * ROOM_CORNER_RADIUS_IN_CELLS,
		minf(room_size.x, room_size.y) * 0.5
	)
	var inner_start := room_start + Vector2.ONE * corner_radius
	var inner_end := room_end - Vector2.ONE * corner_radius
	var radius_squared := corner_radius * corner_radius
	for y in range(start_y, end_y):
		for x in range(start_x, end_x):
			var point := Vector2(x + 0.5, y + 0.5)
			var closest := Vector2(
				clampf(point.x, inner_start.x, inner_end.x),
				clampf(point.y, inner_start.y, inner_end.y)
			)
			if point.distance_squared_to(closest) <= radius_squared:
				pixels[y * pixel_size.x + x] = 255


func _rasterize_segment(
	pixels: PackedByteArray,
	pixel_size: Vector2i,
	segment: DungeonExcavationSegment,
	resolution: int,
	pixel_value: int
) -> void:
	var start := segment.get_start() * resolution
	var end := segment.get_end() * resolution
	var radius := segment.get_width_in_cells() * resolution * 0.5
	var min_x := clampi(floori(minf(start.x, end.x) - radius), 0, pixel_size.x - 1)
	var min_y := clampi(floori(minf(start.y, end.y) - radius), 0, pixel_size.y - 1)
	var max_x := clampi(ceili(maxf(start.x, end.x) + radius), 0, pixel_size.x - 1)
	var max_y := clampi(ceili(maxf(start.y, end.y) + radius), 0, pixel_size.y - 1)
	var delta := end - start
	var length_squared := delta.length_squared()
	if length_squared <= 0.001:
		return
	var radius_squared := radius * radius
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var point := Vector2(x + 0.5, y + 0.5)
			var projection := clampf((point - start).dot(delta) / length_squared, 0.0, 1.0)
			var closest := start + delta * projection
			if point.distance_squared_to(closest) <= radius_squared:
				pixels[y * pixel_size.x + x] = pixel_value
