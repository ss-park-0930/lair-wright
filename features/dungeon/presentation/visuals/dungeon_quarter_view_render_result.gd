class_name DungeonQuarterViewRenderResult
extends RefCounted

var _texture: Texture2D
var _map_size_in_cells: Vector2i
var _pixels_per_cell: int
var _projection: DungeonQuarterViewProjection
var _depth_in_pixels: float
var _output_scale: float


func _init(
	texture: Texture2D = null,
	map_size_in_cells: Vector2i = Vector2i.ZERO,
	pixels_per_cell: int = 1,
	projection: DungeonQuarterViewProjection = null,
	depth_in_pixels: float = 0.0,
	output_scale: float = 1.0
) -> void:
	_texture = texture
	_map_size_in_cells = map_size_in_cells
	_pixels_per_cell = maxi(1, pixels_per_cell)
	_projection = projection
	_depth_in_pixels = maxf(0.0, depth_in_pixels)
	_output_scale = maxf(0.01, output_scale)


func get_texture() -> Texture2D:
	return _texture


func get_texture_size() -> Vector2:
	return _texture.get_size() if _texture != null else Vector2.ZERO


func get_pixels_per_cell() -> int:
	return maxi(1, roundi(float(_pixels_per_cell) * _output_scale))


func get_depth_in_pixels() -> float:
	return _depth_in_pixels * _output_scale


## Projects a map-space point onto the excavated floor plane.
func project_floor_point(map_point: Vector2) -> Vector2:
	if _projection == null:
		return Vector2.ZERO
	var source := map_point * float(_pixels_per_cell)
	return (
		_projection.project_source(source) + Vector2(0.0, _depth_in_pixels)
	) * _output_scale


func is_valid() -> bool:
	return _texture != null \
		and _projection != null \
		and _map_size_in_cells.x > 0 \
		and _map_size_in_cells.y > 0
