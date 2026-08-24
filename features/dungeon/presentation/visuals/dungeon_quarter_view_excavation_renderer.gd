class_name DungeonQuarterViewExcavationRenderer
extends RefCounted

## Render a large structural source and downsample for preview/battle cameras.
## The extra source resolution keeps wide corridor edges and shallow walls clean.
const PIXELS_PER_CELL := 48
const IMAGE_MARGIN := 28
const OUTPUT_SCALE := 0.75

var _rasterizer := DungeonExcavationMaskRasterizer.new()


## Creates the battle-only orthographic quarter-view terrain image.
## The editor must call this only when a preview or battle view is opened.
func create_render(
	geometry: DungeonExcavationGeometry,
	theme: DungeonVisualThemeDefinition
) -> DungeonQuarterViewRenderResult:
	if geometry == null or theme == null or not theme.uses_excavation_renderer():
		return DungeonQuarterViewRenderResult.new()
	var mask := _rasterizer.rasterize(geometry, PIXELS_PER_CELL)
	var mask_size := mask.get_size()
	if mask_size.x <= 0 or mask_size.y <= 0:
		return DungeonQuarterViewRenderResult.new()
	var depth := maxi(
		1,
		roundi(theme.get_battle_excavation_depth_in_cells() * PIXELS_PER_CELL * 2.0)
	)
	var projection := DungeonQuarterViewProjection.new(
		mask_size,
		theme.get_battle_projection_horizontal_shear(),
		IMAGE_MARGIN,
		depth
	)
	var image_size := projection.get_image_size()
	var image := Image.create(image_size.x, image_size.y, false, Image.FORMAT_RGBA8)
	image.fill(theme.get_battle_void_color())
	for diagonal in range(mask_size.x + mask_size.y - 1):
		var min_x := maxi(0, diagonal - mask_size.y + 1)
		var max_x := mini(mask_size.x - 1, diagonal)
		for x in range(min_x, max_x + 1):
			var y := diagonal - x
			_draw_source_sample(image, mask, Vector2i(x, y), projection, depth, theme)
	_draw_far_inner_walls(image, mask, projection, depth, theme)
	_draw_boundary_lips(image, mask, projection, theme)
	image.resize(
		maxi(1, roundi(float(image.get_width()) * OUTPUT_SCALE)),
		maxi(1, roundi(float(image.get_height()) * OUTPUT_SCALE)),
		Image.INTERPOLATE_LANCZOS
	)
	return DungeonQuarterViewRenderResult.new(
		ImageTexture.create_from_image(image),
		geometry.get_map_size_in_cells(),
		PIXELS_PER_CELL,
		projection,
		depth,
		OUTPUT_SCALE
	)


func _draw_source_sample(
	image: Image,
	mask: DungeonExcavationMask,
	position: Vector2i,
	projection: DungeonQuarterViewProjection,
	depth: int,
	theme: DungeonVisualThemeDefinition
) -> void:
	if not mask.is_excavated(position):
		_draw_diamond(
			image,
			Vector2i(projection.project_source(position).round()),
			_resolve_terrain_color(position, mask.get_pixels_per_cell(), theme)
		)
		return
	var projected := Vector2i(projection.project_source(position).round())
	var floor_position := projected + Vector2i(0, depth)
	_draw_diamond(image, floor_position, _resolve_floor_color(position, theme))


func _draw_boundary_lips(
	image: Image,
	mask: DungeonExcavationMask,
	projection: DungeonQuarterViewProjection,
	theme: DungeonVisualThemeDefinition
) -> void:
	var size := mask.get_size()
	for y in range(size.y):
		for x in range(size.x):
			var position := Vector2i(x, y)
			if not mask.is_excavated(position):
				continue
			var outside_north := not mask.is_excavated(position + Vector2i.UP)
			var outside_east := not mask.is_excavated(position + Vector2i.RIGHT)
			var outside_south := not mask.is_excavated(position + Vector2i.DOWN)
			var outside_west := not mask.is_excavated(position + Vector2i.LEFT)
			if not (outside_north or outside_east or outside_south or outside_west):
				continue
			var projected := Vector2i(projection.project_source(position).round())
			var lip_color := theme.get_excavation_lip_light_color()
			if outside_south or outside_west:
				lip_color = theme.get_excavation_lip_dark_color()
			_draw_diamond(
				image,
				projected + Vector2i(0, 2),
				theme.get_excavation_lip_dark_color()
			)
			_draw_diamond(image, projected, lip_color)
			if outside_north or outside_east:
				_draw_diamond(
					image,
					projected - Vector2i(0, 1),
					lip_color.lightened(0.12)
				)


func _draw_far_inner_walls(
	image: Image,
	mask: DungeonExcavationMask,
	projection: DungeonQuarterViewProjection,
	depth: int,
	theme: DungeonVisualThemeDefinition
) -> void:
	var size := mask.get_size()
	for y in range(size.y):
		for x in range(size.x):
			var position := Vector2i(x, y)
			if not mask.is_excavated(position):
				continue
			var outside_north := not mask.is_excavated(position + Vector2i.UP)
			var outside_east := not mask.is_excavated(position + Vector2i.RIGHT)
			if not outside_north and not outside_east:
				continue
			var projected := Vector2i(projection.project_source(position).round())
			var wall_color := theme.get_excavation_wall_face_color()
			if outside_east:
				wall_color = wall_color.lerp(theme.get_excavation_side_wall_color(), 0.55)
			var course_height := maxi(4, roundi(float(PIXELS_PER_CELL) * 0.38))
			var block_width := maxi(5, roundi(float(PIXELS_PER_CELL) * 0.55))
			var edge_coordinate := position.x if outside_north else position.y
			for wall_y in range(2, depth):
				var amount := float(wall_y) / float(maxi(1, depth))
				var course := wall_y / course_height
				var material_color := wall_color.lerp(
					theme.get_excavation_inner_shadow_color(),
					amount * 0.32
				)
				if wall_y % course_height <= 1:
					material_color = material_color.darkened(0.18)
				var staggered_coordinate := edge_coordinate + course * (block_width / 2)
				if staggered_coordinate % block_width == 0:
					material_color = material_color.darkened(0.12)
				_draw_diamond(
					image,
					projected + Vector2i(0, wall_y),
					material_color
				)
			_draw_diamond(
				image,
				projected + Vector2i(0, depth),
				theme.get_excavation_inner_shadow_color().lerp(
					theme.get_excavation_floor_color(),
					0.2
				)
			)

func _resolve_terrain_color(
	position: Vector2i,
	pixels_per_cell: int,
	theme: DungeonVisualThemeDefinition
) -> Color:
	var grid_line := position.x % pixels_per_cell == 0 \
		or position.y % pixels_per_cell == 0
	if grid_line:
		return theme.get_battle_grid_color()
	var variation := float((position.x * 17 + position.y * 31) % 9) / 80.0
	return theme.get_battle_terrain_color().lightened(variation)


func _resolve_floor_color(
	position: Vector2i,
	theme: DungeonVisualThemeDefinition
) -> Color:
	var variation := float((position.x * 13 + position.y * 7) % 7) / 100.0
	return theme.get_excavation_floor_color().lightened(variation)


func _draw_diamond(image: Image, center: Vector2i, color: Color) -> void:
	_set_pixel_safe(image, center + Vector2i(0, -1), color)
	for x_offset in range(-2, 3):
		_set_pixel_safe(image, center + Vector2i(x_offset, 0), color)
	for x_offset in range(-1, 2):
		_set_pixel_safe(image, center + Vector2i(x_offset, 1), color)


func _set_pixel_safe(image: Image, position: Vector2i, color: Color) -> void:
	if position.x >= 0 and position.y >= 0 \
		and position.x < image.get_width() and position.y < image.get_height():
		image.set_pixelv(position, color)
