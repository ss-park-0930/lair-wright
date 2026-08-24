class_name DungeonVisualThemeRenderer
extends RefCounted


func draw_background(
	target: CanvasItem,
	canvas_rect: Rect2,
	theme: DungeonVisualThemeDefinition
) -> bool:
	if theme == null or theme.get_background_texture() == null:
		return false
	target.draw_texture_rect(
		theme.get_background_texture(),
		canvas_rect,
		theme.is_background_tiled(),
		theme.get_background_tint()
	)
	var overlay := theme.get_ambient_overlay()
	if overlay.a > 0.0:
		target.draw_rect(canvas_rect, overlay, true)
	return true


func draw_path(
	target: CanvasItem,
	center: Vector2,
	directions: PackedInt32Array,
	cell_size: float,
	theme: DungeonVisualThemeDefinition
) -> bool:
	if theme == null or theme.get_path_segment_texture() == null:
		return false
	var width := maxf(5.0, cell_size * theme.get_path_width_ratio())
	var length := cell_size * 0.55
	var path_offsets: Array[Vector2] = []
	for direction in directions:
		var offset := Vector2(PathDirection.get_offset(direction))
		path_offsets.append(offset)
		_draw_path_shadow(target, center, center + offset * length, width, theme)
	for offset in path_offsets:
		_draw_path_texture_between(target, center, center + offset * length, width, theme)
	var junction_texture := theme.get_path_junction_texture()
	if junction_texture != null:
		var junction_size := width * theme.get_path_junction_scale()
		var junction_rect := Rect2(center - Vector2.ONE * junction_size * 0.5, Vector2.ONE * junction_size)
		target.draw_texture_rect(junction_texture, junction_rect, false, theme.get_path_tint())
	else:
		target.draw_circle(center, width * 0.52, theme.get_path_tint(), true, -1.0, true)
	_draw_path_readability_guide(target, center, path_offsets, length, width, theme)
	return true


func draw_connection(
	target: CanvasItem,
	start: Vector2,
	end: Vector2,
	cell_size: float,
	theme: DungeonVisualThemeDefinition
) -> bool:
	if theme == null or theme.get_path_segment_texture() == null or start.is_equal_approx(end):
		return false
	var width := maxf(5.0, cell_size * theme.get_path_width_ratio())
	_draw_path_shadow(target, start, end, width, theme)
	_draw_path_texture_between(target, start, end, width, theme)
	return true


func _draw_path_shadow(
	target: CanvasItem,
	start: Vector2,
	end: Vector2,
	path_width: float,
	theme: DungeonVisualThemeDefinition
) -> void:
	var color := theme.get_path_shadow_color()
	if color.a <= 0.0:
		return
	var width := path_width * theme.get_path_shadow_width_ratio()
	target.draw_line(start, end, color, width, true)
	target.draw_circle(start, width * 0.5, color, true, -1.0, true)
	target.draw_circle(end, width * 0.5, color, true, -1.0, true)


func _draw_path_texture_between(
	target: CanvasItem,
	start: Vector2,
	end: Vector2,
	path_width: float,
	theme: DungeonVisualThemeDefinition
) -> void:
	var delta := end - start
	var distance := delta.length()
	if distance <= 0.001:
		return
	target.draw_set_transform(start, delta.angle(), Vector2.ONE)
	var destination := Rect2(
		Vector2(-path_width * 0.5, -path_width * 0.5),
		Vector2(distance + path_width, path_width)
	)
	var texture := theme.get_path_segment_texture()
	var crop_ratio := theme.get_path_texture_vertical_crop_ratio()
	if crop_ratio > 0.0:
		var texture_size := texture.get_size()
		var source := Rect2(
			Vector2(0.0, texture_size.y * crop_ratio),
			Vector2(texture_size.x, texture_size.y * (1.0 - crop_ratio * 2.0))
		)
		target.draw_texture_rect_region(
			texture,
			destination,
			source,
			theme.get_path_tint()
		)
	else:
		target.draw_texture_rect(texture, destination, false, theme.get_path_tint())
	target.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_path_readability_guide(
	target: CanvasItem,
	center: Vector2,
	offsets: Array[Vector2],
	length: float,
	path_width: float,
	theme: DungeonVisualThemeDefinition
) -> void:
	var color := theme.get_path_readability_color()
	var width_ratio := theme.get_path_readability_width_ratio()
	if color.a <= 0.0 or width_ratio <= 0.0:
		return
	var guide_width := maxf(1.0, path_width * width_ratio)
	for offset in offsets:
		target.draw_line(center, center + offset * length, color, guide_width, true)
	target.draw_circle(center, guide_width * 0.5, color, true, -1.0, true)


func draw_room(
	target: CanvasItem,
	room_rect: Rect2,
	theme: DungeonVisualThemeDefinition
) -> bool:
	if theme == null or theme.get_room_texture() == null:
		return false
	target.draw_texture_rect(theme.get_room_texture(), room_rect, false, theme.get_room_tint())
	return true


func draw_facility(
	target: CanvasItem,
	facility_rect: Rect2,
	theme: DungeonVisualThemeDefinition
) -> bool:
	if theme == null or theme.get_facility_texture() == null:
		return false
	target.draw_texture_rect(
		theme.get_facility_texture(),
		facility_rect,
		false,
		theme.get_facility_tint()
	)
	return true


func draw_marker(
	target: CanvasItem,
	marker_rect: Rect2,
	kind: DungeonMapGraphNodeKind.Value,
	theme: DungeonVisualThemeDefinition
) -> bool:
	if theme == null:
		return false
	var texture: Texture2D
	match kind:
		DungeonMapGraphNodeKind.Value.ENTRANCE:
			texture = theme.get_entrance_texture()
		DungeonMapGraphNodeKind.Value.HERO_GUARD:
			texture = theme.get_hero_guard_texture()
		DungeonMapGraphNodeKind.Value.NEST:
			texture = theme.get_nest_texture()
	if texture == null:
		return false
	target.draw_texture_rect(texture, marker_rect, false, Color.WHITE)
	return true
