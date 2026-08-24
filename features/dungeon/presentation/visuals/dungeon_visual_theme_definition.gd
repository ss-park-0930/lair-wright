class_name DungeonVisualThemeDefinition
extends Resource

@export var _theme_id: StringName = &""
@export var _display_name_key: StringName = &""
@export var _background_texture: Texture2D
@export var _locked_region_texture: Texture2D
@export var _path_segment_texture: Texture2D
@export var _path_junction_texture: Texture2D
@export var _room_texture: Texture2D
@export var _facility_texture: Texture2D
@export var _entrance_texture: Texture2D
@export var _hero_guard_texture: Texture2D
@export var _nest_texture: Texture2D
@export var _background_tint := Color.WHITE
@export var _background_tiled := true
@export var _path_tint := Color.WHITE
@export_range(0.1, 1.0, 0.01) var _path_width_ratio := 0.24
@export_range(0.0, 0.45, 0.01) var _path_texture_vertical_crop_ratio := 0.0
@export var _path_shadow_color := Color(0.0, 0.0, 0.0, 0.0)
@export_range(1.0, 2.0, 0.05) var _path_shadow_width_ratio := 1.0
@export_range(0.5, 2.5, 0.05) var _path_junction_scale := 1.3
@export var _path_readability_color := Color(0.0, 0.0, 0.0, 0.0)
@export_range(0.0, 1.0, 0.05) var _path_readability_width_ratio := 0.0
@export var _room_tint := Color.WHITE
@export var _facility_tint := Color.WHITE
@export var _ambient_overlay := Color(0.1, 0.015, 0.0, 0.2)
@export var _uses_excavation_renderer := false
@export_range(0.2, 1.0, 0.01) var _excavation_corridor_width_ratio := 0.5
@export_range(0.02, 0.3, 0.01) var _excavation_wall_height_ratio := 0.12
@export var _excavation_projection_direction := Vector2(-1.0, 1.0)
@export var _excavation_floor_color := Color(0.31, 0.29, 0.27, 1.0)
@export var _excavation_wall_face_color := Color(0.13, 0.11, 0.1, 1.0)
@export var _excavation_side_wall_color := Color(0.19, 0.16, 0.13, 1.0)
@export var _excavation_lip_light_color := Color(0.48, 0.44, 0.39, 1.0)
@export var _excavation_lip_dark_color := Color(0.2, 0.17, 0.15, 1.0)
@export var _excavation_inner_shadow_color := Color(0.08, 0.06, 0.05, 1.0)
@export var _excavation_outer_shadow_color := Color(0.02, 0.015, 0.01, 0.7)
@export_range(0.25, 2.0, 0.05) var _battle_excavation_depth_in_cells := 1.0
@export var _battle_terrain_color := Color(0.075, 0.07, 0.065, 1.0)
@export var _battle_grid_color := Color(0.15, 0.14, 0.13, 1.0)
@export var _battle_void_color := Color(0.012, 0.01, 0.01, 1.0)
@export_range(-0.6, 0.6, 0.01) var _battle_projection_horizontal_shear := -0.32


func get_id() -> StringName:
	return _theme_id


func get_display_name_key() -> StringName:
	return _display_name_key


func get_background_texture() -> Texture2D:
	return _background_texture


func get_locked_region_texture() -> Texture2D:
	return _locked_region_texture


func get_path_segment_texture() -> Texture2D:
	return _path_segment_texture


func get_path_junction_texture() -> Texture2D:
	return _path_junction_texture


func get_room_texture() -> Texture2D:
	return _room_texture


func get_facility_texture() -> Texture2D:
	return _facility_texture


func get_entrance_texture() -> Texture2D:
	return _entrance_texture


func get_hero_guard_texture() -> Texture2D:
	return _hero_guard_texture


func get_nest_texture() -> Texture2D:
	return _nest_texture


func get_background_tint() -> Color:
	return _background_tint


func is_background_tiled() -> bool:
	return _background_tiled


func get_path_tint() -> Color:
	return _path_tint


func get_path_width_ratio() -> float:
	return _path_width_ratio


func get_path_texture_vertical_crop_ratio() -> float:
	return _path_texture_vertical_crop_ratio


func get_path_shadow_color() -> Color:
	return _path_shadow_color


func get_path_shadow_width_ratio() -> float:
	return _path_shadow_width_ratio


func get_path_junction_scale() -> float:
	return _path_junction_scale


func get_path_readability_color() -> Color:
	return _path_readability_color


func get_path_readability_width_ratio() -> float:
	return _path_readability_width_ratio


func get_room_tint() -> Color:
	return _room_tint


func get_facility_tint() -> Color:
	return _facility_tint


func get_ambient_overlay() -> Color:
	return _ambient_overlay


func uses_excavation_renderer() -> bool:
	return _uses_excavation_renderer


func get_excavation_corridor_width_ratio() -> float:
	return _excavation_corridor_width_ratio


func get_excavation_wall_height_ratio() -> float:
	return _excavation_wall_height_ratio


func get_excavation_projection_direction() -> Vector2:
	if _excavation_projection_direction.is_zero_approx():
		return Vector2(-1.0, 1.0)
	return _excavation_projection_direction


func get_excavation_floor_color() -> Color:
	return _excavation_floor_color


func get_excavation_wall_face_color() -> Color:
	return _excavation_wall_face_color


func get_excavation_side_wall_color() -> Color:
	return _excavation_side_wall_color


func get_excavation_lip_light_color() -> Color:
	return _excavation_lip_light_color


func get_excavation_lip_dark_color() -> Color:
	return _excavation_lip_dark_color


func get_excavation_inner_shadow_color() -> Color:
	return _excavation_inner_shadow_color


func get_excavation_outer_shadow_color() -> Color:
	return _excavation_outer_shadow_color


func get_battle_excavation_depth_in_cells() -> float:
	return _battle_excavation_depth_in_cells


func get_battle_terrain_color() -> Color:
	return _battle_terrain_color


func get_battle_grid_color() -> Color:
	return _battle_grid_color


func get_battle_void_color() -> Color:
	return _battle_void_color


func get_battle_projection_horizontal_shear() -> float:
	return _battle_projection_horizontal_shear


func is_valid() -> bool:
	return not _theme_id.is_empty() \
		and not _display_name_key.is_empty()
