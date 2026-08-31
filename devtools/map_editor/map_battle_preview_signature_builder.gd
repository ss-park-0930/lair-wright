class_name MapBattlePreviewSignatureBuilder
extends RefCounted


func build(
	geometry: DungeonExcavationGeometry,
	theme: DungeonVisualThemeDefinition
) -> StringName:
	if geometry == null or theme == null:
		return &""
	var parts := PackedStringArray([
		"%d,%d" % [
			geometry.get_map_size_in_cells().x,
			geometry.get_map_size_in_cells().y,
		],
		String(theme.get_id()),
		"%.4f" % theme.get_battle_projection_horizontal_shear(),
		"%.4f" % theme.get_battle_excavation_depth_in_cells(),
		theme.get_battle_void_color().to_html(true),
		theme.get_battle_terrain_color().to_html(true),
		theme.get_battle_grid_color().to_html(true),
		theme.get_excavation_floor_color().to_html(true),
		theme.get_excavation_wall_face_color().to_html(true),
		theme.get_excavation_side_wall_color().to_html(true),
		theme.get_excavation_lip_light_color().to_html(true),
		theme.get_excavation_lip_dark_color().to_html(true),
		theme.get_excavation_inner_shadow_color().to_html(true),
	])
	for room in geometry.get_rooms():
		parts.append(
			"r:%.4f,%.4f,%.4f,%.4f"
			% [room.position.x, room.position.y, room.size.x, room.size.y]
		)
	for segment in geometry.get_segments():
		parts.append(
			"s:%.4f,%.4f,%.4f,%.4f,%.4f"
			% [
				segment.get_start().x,
				segment.get_start().y,
				segment.get_end().x,
				segment.get_end().y,
				segment.get_width_in_cells(),
			]
		)
	for opening in geometry.get_boundary_openings():
		parts.append(
			"o:%.4f,%.4f,%.4f,%.4f,%.4f"
			% [
				opening.get_start().x,
				opening.get_start().y,
				opening.get_end().x,
				opening.get_end().y,
				opening.get_width_in_cells(),
			]
		)
	return StringName("|".join(parts).sha256_text())
