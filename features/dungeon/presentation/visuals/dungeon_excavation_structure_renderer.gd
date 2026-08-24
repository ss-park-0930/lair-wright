class_name DungeonExcavationStructureRenderer
extends RefCounted

const RASTER_PIXELS_PER_CELL := 20

var _rasterizer := DungeonExcavationMaskRasterizer.new()


func create_layers(
	geometry: DungeonExcavationGeometry,
	theme: DungeonVisualThemeDefinition
) -> DungeonExcavationRenderLayers:
	if geometry == null or theme == null or not theme.uses_excavation_renderer():
		return null
	var mask := _rasterizer.rasterize(geometry, RASTER_PIXELS_PER_CELL)
	var size := mask.get_size()
	if size.x <= 0 or size.y <= 0:
		return null
	var rear_image := _create_transparent_image(size)
	var floor_image := _create_transparent_image(size)
	var front_image := _create_transparent_image(size)
	var projection_depth := maxi(
		1,
		roundi(theme.get_excavation_wall_height_ratio() * mask.get_pixels_per_cell())
	)
	var shadow_depth := projection_depth + maxi(1, ceili(float(projection_depth) * 0.65))
	var projection_direction := _get_projection_direction(theme)
	for y in range(size.y):
		for x in range(size.x):
			var position := Vector2i(x, y)
			if mask.is_excavated(position):
				floor_image.set_pixel(x, y, _resolve_floor_color(mask, position, theme))
				continue
			var wall_source := _find_projected_source(
				mask,
				position,
				projection_direction,
				1,
				projection_depth
			)
			if wall_source != Vector2i(-1, -1):
				front_image.set_pixel(
					x,
					y,
					_resolve_wall_color(mask, wall_source, theme)
				)
				continue
			var shadow_source := _find_projected_source(
				mask,
				position,
				projection_direction,
				projection_depth + 1,
				shadow_depth
			)
			if shadow_source != Vector2i(-1, -1):
				rear_image.set_pixel(x, y, theme.get_excavation_outer_shadow_color())
	return DungeonExcavationRenderLayers.new(
		ImageTexture.create_from_image(rear_image),
		ImageTexture.create_from_image(floor_image),
		ImageTexture.create_from_image(front_image)
	)


func _create_transparent_image(size: Vector2i) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	return image


func _resolve_floor_color(
	mask: DungeonExcavationMask,
	position: Vector2i,
	theme: DungeonVisualThemeDefinition
) -> Color:
	var floor_color := theme.get_excavation_floor_color()
	var top_outside := not mask.is_excavated(position + Vector2i.UP)
	var left_outside := not mask.is_excavated(position + Vector2i.LEFT)
	var bottom_outside := not mask.is_excavated(position + Vector2i.DOWN)
	var right_outside := not mask.is_excavated(position + Vector2i.RIGHT)
	if top_outside or right_outside:
		return theme.get_excavation_lip_light_color()
	if bottom_outside or left_outside:
		return theme.get_excavation_lip_dark_color()
	if not mask.is_excavated(position + Vector2i(1, -1)):
		return floor_color.lerp(theme.get_excavation_inner_shadow_color(), 0.65)
	return floor_color


func _get_projection_direction(theme: DungeonVisualThemeDefinition) -> Vector2i:
	var authored := theme.get_excavation_projection_direction()
	var x_direction := -1 if authored.x < 0.0 else 1
	var y_direction := -1 if authored.y < 0.0 else 1
	return Vector2i(x_direction, y_direction)


func _find_projected_source(
	mask: DungeonExcavationMask,
	position: Vector2i,
	projection_direction: Vector2i,
	start_depth: int,
	end_depth: int
) -> Vector2i:
	for depth in range(start_depth, end_depth + 1):
		var source := position - projection_direction * depth
		if mask.is_excavated(source):
			return source
	return Vector2i(-1, -1)


func _resolve_wall_color(
	mask: DungeonExcavationMask,
	source: Vector2i,
	theme: DungeonVisualThemeDefinition
) -> Color:
	var south_exposed := not mask.is_excavated(source + Vector2i.DOWN)
	var west_exposed := not mask.is_excavated(source + Vector2i.LEFT)
	if west_exposed and not south_exposed:
		return theme.get_excavation_side_wall_color()
	if south_exposed and not west_exposed:
		return theme.get_excavation_wall_face_color()
	return theme.get_excavation_wall_face_color().lerp(
		theme.get_excavation_side_wall_color(),
		0.5
	)
