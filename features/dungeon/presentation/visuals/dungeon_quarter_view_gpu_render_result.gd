class_name DungeonQuarterViewGpuRenderResult
extends DungeonQuarterViewRenderResult

var _material: ShaderMaterial
var _projected_texture_size := Vector2.ZERO


func _init(
	mask_texture: Texture2D = null,
	material: ShaderMaterial = null,
	projected_texture_size: Vector2 = Vector2.ZERO,
	map_size_in_cells: Vector2i = Vector2i.ZERO,
	pixels_per_cell: int = 1,
	projection: DungeonQuarterViewProjection = null,
	depth_in_pixels: float = 0.0,
	output_scale: float = 1.0
) -> void:
	super(
		mask_texture,
		map_size_in_cells,
		pixels_per_cell,
		projection,
		depth_in_pixels,
		output_scale
	)
	_material = material
	_projected_texture_size = projected_texture_size


func get_material() -> ShaderMaterial:
	return _material


func get_texture_size() -> Vector2:
	return _projected_texture_size


func is_valid() -> bool:
	return (
		super.is_valid()
		and _material != null
		and _projected_texture_size.x > 0.0
		and _projected_texture_size.y > 0.0
	)
