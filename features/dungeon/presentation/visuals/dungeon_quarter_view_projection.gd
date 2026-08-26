class_name DungeonQuarterViewProjection
extends RefCounted

## The battle view is an oblique projection, not a rotated isometric diamond.
## Keeping the X basis horizontal guarantees parallel top and bottom edges.
const BASE_X_AXIS := Vector2(1.6, 0.0)

var _basis_x: Vector2
var _basis_y: Vector2
var _origin: Vector2
var _image_size: Vector2i


func _init(
	source_size: Vector2i = Vector2i.ZERO,
	horizontal_shear: float = -0.32,
	margin: int = 0,
	vertical_extension: int = 0
) -> void:
	_basis_x = BASE_X_AXIS
	_basis_y = Vector2(horizontal_shear, 1.0)
	var max_source := Vector2(
		maxi(0, source_size.x - 1),
		maxi(0, source_size.y - 1)
	)
	var corners: Array[Vector2] = [
		Vector2.ZERO,
		_basis_x * max_source.x,
		_basis_y * max_source.y,
		_basis_x * max_source.x + _basis_y * max_source.y,
	]
	var minimum := corners[0]
	var maximum := corners[0]
	for corner in corners:
		minimum.x = minf(minimum.x, corner.x)
		minimum.y = minf(minimum.y, corner.y)
		maximum.x = maxf(maximum.x, corner.x)
		maximum.y = maxf(maximum.y, corner.y)
	_origin = Vector2.ONE * float(margin) - minimum
	_image_size = Vector2i(
		ceili(maximum.x - minimum.x) + margin * 2 + 5,
		ceili(maximum.y - minimum.y) + margin * 2 + vertical_extension + 5
	)


func project_source(source_position: Vector2) -> Vector2:
	return _origin \
		+ _basis_x * source_position.x \
		+ _basis_y * source_position.y


func get_image_size() -> Vector2i:
	return _image_size


func get_origin() -> Vector2:
	return _origin


func get_x_axis() -> Vector2:
	return _basis_x


func get_y_axis() -> Vector2:
	return _basis_y
