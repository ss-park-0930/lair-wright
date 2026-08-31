class_name MapBattlePreviewCanvas
extends Control

const PREVIEW_PADDING := 20.0
const ROOM_MARKER_RADIUS := 14.0
const OBJECTIVE_ICON_SIZE := 46.0
const MAX_CACHE_ENTRIES := 6
const LOADING_SPINNER_RADIUS := 24.0

var _document: DungeonMapGraphDocument
var _theme: DungeonVisualThemeDefinition
var _render_result: DungeonQuarterViewRenderResult
var _gpu_renderer := DungeonQuarterViewGpuExcavationRenderer.new()
var _signature_builder := MapBattlePreviewSignatureBuilder.new()
var _terrain_surface: MapBattlePreviewTerrainSurface
var _render_thread: Thread
var _active_request: MapBattlePreviewRenderRequest
var _queued_request: MapBattlePreviewRenderRequest
var _requested_signature: StringName = &""
var _cache_signatures: Array[StringName] = []
var _cache_results: Array[DungeonQuarterViewGpuRenderResult] = []
var _loading := false
var _loading_phase := 0.0


func _ready() -> void:
	_terrain_surface = MapBattlePreviewTerrainSurface.new()
	_terrain_surface.name = "BattlePreviewTerrainSurface"
	add_child(_terrain_surface)
	resized.connect(_layout_terrain_surface)
	set_process(false)


func _exit_tree() -> void:
	if _render_thread != null:
		_render_thread.wait_to_finish()


func configure(
	document: DungeonMapGraphDocument,
	theme: DungeonVisualThemeDefinition,
	path_piece_catalog: PathPieceCatalog
) -> void:
	_document = document
	_theme = theme
	if document == null or theme == null or path_piece_catalog == null:
		_queued_request = null
		_requested_signature = &""
		_apply_render_result(null)
		return
	var geometry_builder := MapBattlePreviewGeometryBuilder.new(path_piece_catalog)
	var geometry := geometry_builder.build(
		document,
		theme.get_excavation_corridor_width_ratio()
	)
	var signature := _signature_builder.build(geometry, theme)
	_requested_signature = signature
	var cached := _get_cached_render(signature)
	if cached != null:
		_queued_request = null
		_apply_render_result(cached)
		return
	var request := MapBattlePreviewRenderRequest.new(signature, geometry, theme)
	_loading = true
	_render_result = null
	if _terrain_surface != null:
		_terrain_surface.configure(null)
	if _render_thread != null:
		_queued_request = request
		set_process(true)
		queue_redraw()
		return
	_start_request(request)


func show_loading() -> void:
	_loading = true
	_render_result = null
	if _terrain_surface != null:
		_terrain_surface.configure(null)
	set_process(true)
	queue_redraw()


func is_loading() -> bool:
	return _loading


func get_cache_entry_count() -> int:
	return _cache_results.size()


func get_render_result() -> DungeonQuarterViewRenderResult:
	return _render_result


func _process(delta: float) -> void:
	if _loading:
		_loading_phase = fmod(_loading_phase + delta * 3.6, TAU)
		queue_redraw()
	if _render_thread == null or _render_thread.is_alive():
		return
	var mask := _render_thread.wait_to_finish() as DungeonExcavationMask
	_render_thread = null
	var completed_request := _active_request
	_active_request = null
	if completed_request != null and mask != null:
		var result := _gpu_renderer.create_render_from_mask(
			mask,
			completed_request.geometry,
			completed_request.theme
		)
		_store_cached_render(completed_request.signature, result)
		if completed_request.signature == _requested_signature:
			_apply_render_result(result)
	if _queued_request != null:
		var next_request := _queued_request
		_queued_request = null
		if next_request.signature == _requested_signature:
			var cached := _get_cached_render(next_request.signature)
			if cached != null:
				_apply_render_result(cached)
			else:
				_start_request(next_request)
	if _render_thread == null and _queued_request == null:
		if _render_result == null:
			_loading = false
			queue_redraw()
		set_process(false)


func _draw() -> void:
	if _loading or _render_result == null or not _render_result.is_valid():
		draw_rect(Rect2(Vector2.ZERO, size), Color("0b0908"), true)
	if _loading:
		_draw_loading_state()
		return
	if _render_result == null or not _render_result.is_valid():
		_draw_centered_message(&"DEV_MAP_EDITOR_BATTLE_PREVIEW_UNAVAILABLE")
		return
	var render_rect := _get_render_rect()
	if not _render_result is DungeonQuarterViewGpuRenderResult:
		draw_texture_rect(_render_result.get_texture(), render_rect, false)
	_draw_room_capacity_markers(render_rect)
	_draw_map_markers(render_rect)
	_draw_depth_legend()


func _start_request(request: MapBattlePreviewRenderRequest) -> void:
	_active_request = request
	_render_thread = Thread.new()
	var error := _render_thread.start(
		_rasterize_geometry.bind(request.geometry)
	)
	if error != OK:
		_render_thread = null
		_active_request = null
		_loading = false
		queue_redraw()
		set_process(false)
		return
	_loading = true
	set_process(true)
	queue_redraw()


func _rasterize_geometry(
	geometry: DungeonExcavationGeometry
) -> DungeonExcavationMask:
	return DungeonQuarterViewGpuExcavationRenderer.new().create_mask(geometry)


func _apply_render_result(
	render_result: DungeonQuarterViewGpuRenderResult
) -> void:
	_render_result = render_result
	_loading = false
	if _terrain_surface != null:
		_terrain_surface.configure(render_result)
	_layout_terrain_surface()
	queue_redraw()
	set_process(_render_thread != null)


func _get_cached_render(
	signature: StringName
) -> DungeonQuarterViewGpuRenderResult:
	var index := _cache_signatures.find(signature)
	if index < 0:
		return null
	var result := _cache_results[index]
	_cache_signatures.remove_at(index)
	_cache_results.remove_at(index)
	_cache_signatures.append(signature)
	_cache_results.append(result)
	return result


func _store_cached_render(
	signature: StringName,
	render_result: DungeonQuarterViewGpuRenderResult
) -> void:
	if render_result == null or not render_result.is_valid():
		return
	var existing_index := _cache_signatures.find(signature)
	if existing_index >= 0:
		_cache_signatures.remove_at(existing_index)
		_cache_results.remove_at(existing_index)
	_cache_signatures.append(signature)
	_cache_results.append(render_result)
	while _cache_signatures.size() > MAX_CACHE_ENTRIES:
		_cache_signatures.remove_at(0)
		_cache_results.remove_at(0)


func _layout_terrain_surface() -> void:
	if _terrain_surface == null:
		return
	if _render_result == null or not _render_result.is_valid():
		_terrain_surface.hide()
		return
	var render_rect := _get_render_rect()
	_terrain_surface.position = render_rect.position
	_terrain_surface.size = render_rect.size


func _get_render_rect() -> Rect2:
	var texture_size := _render_result.get_texture_size()
	var available := size - Vector2.ONE * PREVIEW_PADDING * 2.0
	var scale_factor := minf(
		available.x / maxf(1.0, texture_size.x),
		available.y / maxf(1.0, texture_size.y)
	)
	var draw_size := texture_size * maxf(0.01, scale_factor)
	return Rect2((size - draw_size) * 0.5, draw_size)


func _draw_loading_state() -> void:
	var center := size * 0.5
	var start_angle := _loading_phase
	var end_angle := start_angle + PI * 1.45
	draw_arc(
		center - Vector2(0.0, 18.0),
		LOADING_SPINNER_RADIUS,
		start_angle,
		end_angle,
		32,
		Color("d7b46a"),
		5.0,
		true
	)
	var text := tr(&"DEV_MAP_EDITOR_BATTLE_PREVIEW_LOADING")
	var font := ThemeDB.fallback_font
	var font_size := 18
	var text_size := font.get_string_size(
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size
	)
	draw_string(
		font,
		center + Vector2(-text_size.x * 0.5, 44.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color("ddd1bf")
	)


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
		if not DungeonMapGraphNodeKind.is_path_marker(node.kind) \
			and not DungeonMapGraphNodeKind.is_objective_room(node.kind):
			continue
		if node.kind == DungeonMapGraphNodeKind.Value.ENTRANCE:
			_draw_entrance_arrow(node, render_rect)
			continue
		var anchor := RoomFootprint.resolve_anchor_subcell(
			node.grid_position,
			node.room_subcell_position
		)
		var side := float(RoomFootprint.get_side_in_subcells(node.room_capacity))
		var room_center := (Vector2(anchor) + Vector2.ONE * side * 0.5) \
			/ float(RoomFootprint.SUBCELLS_PER_MAP_CELL)
		var center := _project_to_render_rect(room_center, render_rect)
		MapObjectiveRoomIconRenderer.draw_icon(
			self,
			center,
			OBJECTIVE_ICON_SIZE,
			node.kind
		)


func _draw_entrance_arrow(
	entrance: DungeonMapGraphNodeDocument,
	render_rect: Rect2
) -> void:
	if not PathDirection.is_valid(entrance.marker_connection_direction):
		return
	var forward := Vector2(
		PathDirection.get_offset(entrance.marker_connection_direction)
	).normalized()
	var side := Vector2(-forward.y, forward.x)
	var center := Vector2(entrance.grid_position) + Vector2.ONE * 0.5
	var tail := center - forward * 0.3
	var neck := center + forward * 0.06
	var tip := center + forward * 0.36
	var arrow_map_points := PackedVector2Array([
		tail - side * 0.07,
		neck - side * 0.07,
		neck - side * 0.18,
		tip,
		neck + side * 0.18,
		neck + side * 0.07,
		tail + side * 0.07,
	])
	var arrow_points := PackedVector2Array()
	for point in arrow_map_points:
		arrow_points.append(_project_to_render_rect(point, render_rect))
	var shadow_points := PackedVector2Array()
	for point in arrow_points:
		shadow_points.append(point + Vector2(2.0, 3.0))
	draw_colored_polygon(shadow_points, Color(0.0, 0.0, 0.0, 0.7))
	draw_colored_polygon(arrow_points, Color("59b8e8"))
	var outline := arrow_points.duplicate()
	outline.append(arrow_points[0])
	draw_polyline(outline, Color("d9f3ff"), 2.0, true)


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
