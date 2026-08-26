class_name DungeonQuarterViewGpuExcavationRenderer
extends RefCounted

const PIXELS_PER_CELL := 48
const IMAGE_MARGIN := 28
const OUTPUT_SCALE := 0.75
const SHADER: Shader = preload(
	"res://features/dungeon/presentation/visuals/dungeon_quarter_view_gpu_excavation.gdshader"
)

var _rasterizer := DungeonExcavationMaskRasterizer.new()


## Rasterization is CPU-only and may run on a worker thread.
func create_mask(geometry: DungeonExcavationGeometry) -> DungeonExcavationMask:
	return _rasterizer.rasterize(geometry, PIXELS_PER_CELL)


## Creates GPU resources from an immutable mask. Call only on the main thread.
func create_render_from_mask(
	mask: DungeonExcavationMask,
	geometry: DungeonExcavationGeometry,
	theme: DungeonVisualThemeDefinition
) -> DungeonQuarterViewGpuRenderResult:
	if (
		mask == null
		or geometry == null
		or theme == null
		or not theme.uses_excavation_renderer()
	):
		return DungeonQuarterViewGpuRenderResult.new()
	var mask_size := mask.get_size()
	if mask_size.x <= 0 or mask_size.y <= 0:
		return DungeonQuarterViewGpuRenderResult.new()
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
	var mask_image := Image.create_from_data(
		mask_size.x,
		mask_size.y,
		false,
		Image.FORMAT_L8,
		mask.get_pixels_copy()
	)
	var mask_texture := ImageTexture.create_from_image(mask_image)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("excavation_mask", mask_texture)
	shader_material.set_shader_parameter("mask_size", Vector2(mask_size))
	shader_material.set_shader_parameter(
		"projection_size",
		Vector2(projection.get_image_size())
	)
	shader_material.set_shader_parameter("projection_origin", projection.get_origin())
	shader_material.set_shader_parameter(
		"projection_x_scale",
		projection.get_x_axis().x
	)
	shader_material.set_shader_parameter(
		"projection_shear",
		projection.get_y_axis().x
	)
	shader_material.set_shader_parameter("depth_pixels", float(depth))
	shader_material.set_shader_parameter("pixels_per_cell", float(PIXELS_PER_CELL))
	shader_material.set_shader_parameter("void_color", theme.get_battle_void_color())
	shader_material.set_shader_parameter(
		"terrain_color",
		theme.get_battle_terrain_color()
	)
	shader_material.set_shader_parameter("grid_color", theme.get_battle_grid_color())
	shader_material.set_shader_parameter("floor_color", theme.get_excavation_floor_color())
	shader_material.set_shader_parameter(
		"wall_face_color",
		theme.get_excavation_wall_face_color()
	)
	shader_material.set_shader_parameter(
		"side_wall_color",
		theme.get_excavation_side_wall_color()
	)
	shader_material.set_shader_parameter(
		"lip_light_color",
		theme.get_excavation_lip_light_color()
	)
	shader_material.set_shader_parameter(
		"lip_dark_color",
		theme.get_excavation_lip_dark_color()
	)
	shader_material.set_shader_parameter(
		"inner_shadow_color",
		theme.get_excavation_inner_shadow_color()
	)
	var projected_size := Vector2(projection.get_image_size()) * OUTPUT_SCALE
	return DungeonQuarterViewGpuRenderResult.new(
		mask_texture,
		shader_material,
		projected_size,
		geometry.get_map_size_in_cells(),
		PIXELS_PER_CELL,
		projection,
		depth,
		OUTPUT_SCALE
	)
