class_name ThornbackCrawlerMapTest
extends Node2D

const MAP_ID := PrototypeDungeonMapCatalog.FIRST_MAP_ID
const THEME_PATH := "res://content/dungeon/visual_themes/fire_dragon_lava_cavern.tres"
const SQUAD_SIZES: Array[int] = [2, 3, 5, 4]
const SQUAD_ROUTE_INDICES: Array[int] = [0, 1, 2, 1]
const SQUAD_SPAWN_DELAYS: Array[float] = [0.0, 0.8, 1.6, 3.4]
const MOVE_SPEED_IN_CELLS := 2.6
const ATTACK_DURATION := 1.04
const HIT_EFFECT_DELAY := 0.58
const HIT_EFFECT_DURATION := ThornbackCrawlerSpriteRenderer.HIT_EFFECT_DURATION
const LOOP_DELAY := 1.25
const PREVIEW_PADDING := 24.0
const TARGET_RADIUS := 13.0
const SPRITE_WIDTH_IN_CELLS := 0.82
const SPRITE_FOOT_SINK_IN_CELLS := 0.46
const ROUTE_MASK_RESOLUTION := 64

var _sprite_renderer := ThornbackCrawlerSpriteRenderer.new()
var _map_definition: DungeonMapDefinition
var _geometry: DungeonExcavationGeometry
var _route_mask: DungeonExcavationMask
var _render_result: DungeonQuarterViewRenderResult
var _squads: Array[ThornbackCrawlerMapSquadState] = []
var _actors: Array[ThornbackCrawlerMapActorState] = []
var _elapsed_time := 0.0
var _completed_attack_count := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_build_map_preview()
	_build_squads()
	_sync_actor_positions()
	get_viewport().size_changed.connect(queue_redraw)
	queue_redraw()


func _process(delta: float) -> void:
	advance_simulation(delta)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("080605"), true)
	if _render_result == null or not _render_result.is_valid():
		return
	var render_rect := _get_render_rect()
	draw_texture_rect(_render_result.get_texture(), render_rect, false)
	_draw_defense_stops(render_rect)
	_draw_actors(render_rect)


## Advances only the presentation demo. It does not invoke combat simulation.
func advance_simulation(delta: float) -> void:
	if delta <= 0.0:
		return
	_elapsed_time += delta
	for squad in _squads:
		_completed_attack_count += squad.advance(
			delta,
			MOVE_SPEED_IN_CELLS,
			ATTACK_DURATION,
			LOOP_DELAY
		)
	_sync_actor_positions()
	queue_redraw()


func get_actor_count() -> int:
	return _actors.size()


func get_squad_count() -> int:
	return _squads.size()


func get_squad_sizes() -> PackedInt32Array:
	var result := PackedInt32Array()
	for squad in _squads:
		result.append(squad.member_count)
	return result


func get_route_count() -> int:
	return 0 if _map_definition == null else _map_definition.get_routes().size()


func get_completed_attack_count() -> int:
	return _completed_attack_count


func get_active_hit_effect_count() -> int:
	var result := 0
	for actor in _actors:
		if actor.is_visible() and _hit_progress_for_actor(actor) > 0.0:
			result += 1
	return result


func get_actor_map_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for actor in _actors:
		if actor.is_visible():
			result.append(actor.map_position)
	return result


func get_render_result() -> DungeonQuarterViewRenderResult:
	return _render_result


func get_geometry() -> DungeonExcavationGeometry:
	return _geometry


func _build_map_preview() -> void:
	_map_definition = PrototypeDungeonMapCatalog.new().get_definition(MAP_ID)
	var theme := load(THEME_PATH) as DungeonVisualThemeDefinition
	assert(_map_definition != null, "prototype dungeon map is required")
	assert(theme != null, "fire-dragon visual theme is required")
	_geometry = DungeonDefinitionPreviewGeometryBuilder.new().build(
		_map_definition,
		theme.get_excavation_corridor_width_ratio()
	)
	_route_mask = DungeonExcavationMaskRasterizer.new().rasterize(
		_geometry,
		ROUTE_MASK_RESOLUTION
	)
	_render_result = DungeonQuarterViewExcavationRenderer.new().create_render(
		_geometry,
		theme
	)


func _build_squads() -> void:
	_squads.clear()
	_actors.clear()
	var routes := _map_definition.get_routes()
	var graph_nodes := _map_definition.get_graph_nodes()
	var room_node_indices := PackedInt32Array()
	var next_enemy_id := 1
	for room in _map_definition.get_room_slots():
		room_node_indices.append(room.get_node_index())
	for squad_index in range(SQUAD_SIZES.size()):
		var route := routes[SQUAD_ROUTE_INDICES[squad_index] % routes.size()]
		var route_points: Array[Vector2] = []
		var stop_waypoints := PackedInt32Array()
		var node_indices := route.get_node_indices()
		for waypoint_index in range(node_indices.size()):
			var node_index := node_indices[waypoint_index]
			route_points.append(Vector2(graph_nodes[node_index]) + Vector2.ONE * 0.5)
			if node_index in room_node_indices \
				or node_index == _map_definition.get_hero_guard_node() \
				or node_index == _map_definition.get_nest_node():
				stop_waypoints.append(waypoint_index)
		var squad := ThornbackCrawlerMapSquadState.new(
			squad_index + 1,
			SQUAD_SIZES[squad_index],
			route_points,
			stop_waypoints,
			SQUAD_SPAWN_DELAYS[squad_index]
		)
		_squads.append(squad)
		for member_index in range(squad.member_count):
			_actors.append(ThornbackCrawlerMapActorState.new(
				next_enemy_id,
				squad,
				member_index
			))
			next_enemy_id += 1


func _sync_actor_positions() -> void:
	for actor in _actors:
		var squad := actor.squad
		if not squad.is_visible():
			actor.visible = false
			continue
		var slot := ThornbackCrawlerSquadFormation.get_slot(
			squad.member_count,
			actor.member_index
		)
		var member_distance := squad.head_distance - slot.x
		if member_distance < 0.0:
			actor.visible = false
			continue
		var base_position := squad.sample_position(member_distance)
		var direction := squad.sample_direction(member_distance)
		var lateral_candidate := base_position + Vector2(-direction.y, direction.x) * slot.y
		actor.map_position = lateral_candidate \
			if _is_excavated(lateral_candidate) else base_position
		actor.movement_direction = direction
		actor.visible = true


func _is_excavated(map_position: Vector2) -> bool:
	if _route_mask == null:
		return false
	var pixel := Vector2i(
		(map_position * float(_route_mask.get_pixels_per_cell())).floor()
	)
	return _route_mask.is_excavated(pixel)


func _get_render_rect() -> Rect2:
	var texture_size := _render_result.get_texture_size()
	var viewport_size := get_viewport_rect().size
	var available := viewport_size - Vector2.ONE * PREVIEW_PADDING * 2.0
	var scale_factor := minf(
		available.x / maxf(1.0, texture_size.x),
		available.y / maxf(1.0, texture_size.y)
	)
	var draw_size := texture_size * maxf(0.01, scale_factor)
	return Rect2((viewport_size - draw_size) * 0.5, draw_size)


func _project_map_point(map_point: Vector2, render_rect: Rect2) -> Vector2:
	var texture_position := _render_result.project_floor_point(map_point)
	var texture_size := _render_result.get_texture_size()
	return render_rect.position + Vector2(
		texture_position.x / maxf(1.0, texture_size.x) * render_rect.size.x,
		texture_position.y / maxf(1.0, texture_size.y) * render_rect.size.y
	)


func _draw_defense_stops(render_rect: Rect2) -> void:
	var graph_nodes := _map_definition.get_graph_nodes()
	for room in _map_definition.get_room_slots():
		_draw_stop_marker(
			_project_map_point(
				Vector2(graph_nodes[room.get_node_index()]) + Vector2.ONE * 0.5,
				render_rect
			),
			Color("785a45")
		)
	_draw_stop_marker(
		_project_map_point(
			Vector2(graph_nodes[_map_definition.get_hero_guard_node()]) + Vector2.ONE * 0.5,
			render_rect
		),
		Color("c6534c")
	)
	_draw_stop_marker(
		_project_map_point(
			Vector2(graph_nodes[_map_definition.get_nest_node()]) + Vector2.ONE * 0.5,
			render_rect
		),
		Color("d19a39")
	)


func _draw_stop_marker(center: Vector2, color: Color) -> void:
	draw_circle(center + Vector2(2.0, 4.0), TARGET_RADIUS + 3.0, Color(0.0, 0.0, 0.0, 0.72))
	draw_circle(center, TARGET_RADIUS, color)
	draw_arc(center, TARGET_RADIUS - 4.0, 0.0, TAU, 24, color.lightened(0.3), 2.0, true)


func _draw_actors(render_rect: Rect2) -> void:
	var visible_actors: Array[ThornbackCrawlerMapActorState] = []
	for actor in _actors:
		if actor.is_visible():
			visible_actors.append(actor)
	visible_actors.sort_custom(func(
		first: ThornbackCrawlerMapActorState,
		second: ThornbackCrawlerMapActorState
	) -> bool:
		return _project_map_point(first.map_position, render_rect).y \
			< _project_map_point(second.map_position, render_rect).y
	)
	var cell_screen_width := _project_map_point(Vector2(1.0, 0.0), render_rect).distance_to(
		_project_map_point(Vector2.ZERO, render_rect)
	)
	var cell_screen_height := _project_map_point(Vector2(0.0, 1.0), render_rect).distance_to(
		_project_map_point(Vector2.ZERO, render_rect)
	)
	var visual_scale := clampf(
		cell_screen_width * SPRITE_WIDTH_IN_CELLS \
			/ ThornbackCrawlerSpriteRenderer.DRAW_SIZE.x,
		0.34,
		0.86
	)
	for actor in visible_actors:
		var floor_position := _project_map_point(actor.map_position, render_rect)
		var direction_end := _project_map_point(
			actor.map_position + actor.movement_direction,
			render_rect
		)
		var screen_direction := (direction_end - floor_position).normalized()
		var sprite_center := floor_position - Vector2(
			0.0,
			ThornbackCrawlerSpriteRenderer.DRAW_SIZE.y * visual_scale * 0.5
		) + Vector2(0.0, cell_screen_height * SPRITE_FOOT_SINK_IN_CELLS)
		_sprite_renderer.draw(
			self,
			sprite_center,
			actor.enemy_id,
			actor.is_attacking(),
			_attack_cooldown_for_frame(actor),
			_elapsed_time,
			screen_direction,
			visual_scale,
			_hit_progress_for_actor(actor),
			-screen_direction
		)


func _attack_cooldown_for_frame(actor: ThornbackCrawlerMapActorState) -> float:
	var local_attack_time := maxf(
		0.0,
		actor.squad.attack_elapsed - float(actor.member_index) * 0.04
	)
	var frame_duration := ATTACK_DURATION / 4.0
	var frame := mini(3, floori(local_attack_time / frame_duration))
	match frame:
		0:
			return 0.60
		1:
			return 0.30
		2:
			return 0.08
		_:
			return 1.20


func _hit_progress_for_actor(actor: ThornbackCrawlerMapActorState) -> float:
	if not actor.is_attacking():
		return 0.0
	var local_attack_time := maxf(
		0.0,
		actor.squad.attack_elapsed - float(actor.member_index) * 0.04
	)
	var hit_elapsed := local_attack_time - HIT_EFFECT_DELAY
	if hit_elapsed < 0.0 or hit_elapsed >= HIT_EFFECT_DURATION:
		return 0.0
	return 1.0 - hit_elapsed / HIT_EFFECT_DURATION
