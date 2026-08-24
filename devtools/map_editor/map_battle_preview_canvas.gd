class_name MapBattlePreviewCanvas
extends Control

const PREVIEW_PADDING := 20.0
const MARKER_RADIUS := 18.0
const ROOM_MARKER_RADIUS := 14.0

var _document: DungeonMapGraphDocument
var _theme: DungeonVisualThemeDefinition
var _render_result: DungeonQuarterViewRenderResult


func configure(
	document: DungeonMapGraphDocument,
	theme: DungeonVisualThemeDefinition,
	path_piece_catalog: PathPieceCatalog
) -> void:
	_document = document
	_theme = theme
	if document == null or theme == null or path_piece_catalog == null:
		_render_result = null
	else:
		var geometry_builder := MapBattlePreviewGeometryBuilder.new(path_piece_catalog)
		var geometry := geometry_builder.build(
			document,
			theme.get_excavation_corridor_width_ratio()
		)
		_render_result = DungeonQuarterViewExcavationRenderer.new().create_render(
			geometry,
			theme
		)
	queue_redraw()


func get_render_result() -> DungeonQuarterViewRenderResult:
	return _render_result


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0908"), true)
	if _render_result == null or not _render_result.is_valid():
		_draw_centered_message(&"DEV_MAP_EDITOR_BATTLE_PREVIEW_UNAVAILABLE")
		return
	var render_rect := _get_render_rect()
	draw_texture_rect(_render_result.get_texture(), render_rect, false)
	_draw_room_capacity_markers(render_rect)
	_draw_map_markers(render_rect)
	_draw_depth_legend()


func _get_render_rect() -> Rect2:
	var texture_size := _render_result.get_texture_size()
	var available := size - Vector2.ONE * PREVIEW_PADDING * 2.0
	var scale_factor := minf(
		available.x / maxf(1.0, texture_size.x),
		available.y / maxf(1.0, texture_size.y)
	)
	var draw_size := texture_size * maxf(0.01, scale_factor)
	return Rect2((size - draw_size) * 0.5, draw_size)


func _draw_room_capacity_markers(render_rect: Rect2) -> void:
	for node in _document.nodes:
		if node.kind != DungeonMapGraphNodeKind.Value.ROOM:
			continue
		var anchor := RoomFootprint.resolve_anchor_subcell(
			node.grid_position,
			node.room_subcell_position
		)
		var side := float(RoomFootprint.get_side_in_subcells(node.room_capacity))
		var map_center := (Vector2(anchor) + Vector2.ONE * side * 0.5) \
			/ float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
		var center := _project_to_render_rect(map_center, render_rect)
		draw_circle(center, ROOM_MARKER_RADIUS, Color(0.08, 0.07, 0.06, 0.88))
		_draw_centered_text(center, str(node.room_capacity), Color("f2dfb4"), 18)


func _draw_map_markers(render_rect: Rect2) -> void:
	for node in _document.nodes:
		if not DungeonMapGraphNodeKind.is_path_marker(node.kind):
			continue
		var center := _project_to_render_rect(
			Vector2(node.grid_position) + Vector2.ONE * 0.5,
			render_rect
		)
		var color := Color("4aa3df")
		var label := "E"
		if node.kind == DungeonMapGraphNodeKind.Value.HERO_GUARD:
			color = Color("e0645b")
			label = "H"
		elif node.kind == DungeonMapGraphNodeKind.Value.NEST:
			color = Color("e8b84e")
			label = "N"
		draw_circle(center + Vector2(2.0, 4.0), MARKER_RADIUS + 2.0, Color(0.0, 0.0, 0.0, 0.7))
		draw_circle(center, MARKER_RADIUS, color)
		_draw_centered_text(center, label, Color("18130e"), 20)


func _project_to_render_rect(map_point: Vector2, render_rect: Rect2) -> Vector2:
	var texture_position := _render_result.project_floor_point(map_point)
	var texture_size := _render_result.get_texture_size()
	return render_rect.position + Vector2(
		texture_position.x / maxf(1.0, texture_size.x) * render_rect.size.x,
		texture_position.y / maxf(1.0, texture_size.y) * render_rect.size.y
	)


func _draw_depth_legend() -> void:
	var text := tr(&"DEV_MAP_EDITOR_BATTLE_PREVIEW_DEPTH_LEGEND")
	var font := ThemeDB.fallback_font
	var font_size := 14
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var position := Vector2(PREVIEW_PADDING, size.y - PREVIEW_PADDING)
	draw_rect(
		Rect2(position - Vector2(8.0, text_size.y + 7.0), text_size + Vector2(16.0, 12.0)),
		Color(0.0, 0.0, 0.0, 0.72),
		true
	)
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color("ddd1bf"))


func _draw_centered_message(key: StringName) -> void:
	var text := tr(key)
	var font := ThemeDB.fallback_font
	var font_size := 18
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	draw_string(
		font,
		(size - text_size) * 0.5 + Vector2(0.0, text_size.y),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color("ddd1bf")
	)


func _draw_centered_text(
	center: Vector2,
	text: String,
	color: Color,
	font_size: int
) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	draw_string(
		font,
		center - Vector2(text_size.x * 0.5, -text_size.y * 0.35),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		color
	)
