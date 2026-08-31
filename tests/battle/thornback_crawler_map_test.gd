extends SceneTree

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene := load(
		"res://scenes/thornback_crawler_map_test.tscn"
	) as PackedScene
	_expect(packed_scene != null, "thornback crawler map-test scene could not load")
	if packed_scene == null:
		_finish()
		return
	var demo := packed_scene.instantiate() as ThornbackCrawlerMapTest
	root.add_child(demo)
	await process_frame
	demo.set_process(false)
	_expect(
		demo.get_render_result() != null and demo.get_render_result().is_valid(),
		"thornback crawler map test did not reuse the battle map renderer"
	)
	_expect(demo.get_geometry() != null, "map test did not build route geometry")
	_expect(demo.get_route_count() == 3, "map test did not reuse all prototype routes")
	_expect(demo.get_squad_count() == 4, "map test did not create every squad size")
	var squad_sizes := demo.get_squad_sizes()
	squad_sizes.sort()
	_expect(
		squad_sizes == PackedInt32Array([2, 3, 4, 5]),
		"map test did not create 2-to-5-member squads"
	)
	_expect(demo.get_actor_count() == 14, "map test did not create all squad members")
	_expect(
		ThornbackCrawlerSpriteRenderer.SPRITE_SHEET.get_width() == 1536 \
			and ThornbackCrawlerSpriteRenderer.SPRITE_SHEET.get_height() == 1024,
		"thornback crawler sprite sheet does not expose two rows of four frames"
	)
	var route_mask := DungeonExcavationMaskRasterizer.new().rasterize(
		demo.get_geometry(),
		64
	)
	var actors_remained_on_paths := true
	var maximum_visible_actor_count := 0
	var first_visible_position := Vector2.ZERO
	var captured_first_position := false
	var moved := false
	var maximum_active_hit_effect_count := 0
	for step in range(720):
		demo.advance_simulation(1.0 / 60.0)
		maximum_active_hit_effect_count = maxi(
			maximum_active_hit_effect_count,
			demo.get_active_hit_effect_count()
		)
		var positions := demo.get_actor_map_positions()
		maximum_visible_actor_count = maxi(maximum_visible_actor_count, positions.size())
		if not positions.is_empty():
			if not captured_first_position:
				first_visible_position = positions[0]
				captured_first_position = true
			elif not first_visible_position.is_equal_approx(positions[0]):
				moved = true
		if step % 8 == 0 \
			and not _are_positions_excavated(positions, route_mask):
			actors_remained_on_paths = false
	_expect(moved, "thornback crawler squads did not move along dungeon routes")
	_expect(
		maximum_visible_actor_count >= 9,
		"squad spawn timing did not display multiple formations together"
	)
	_expect(
		actors_remained_on_paths,
		"thornback crawler left the rendered dungeon path"
	)
	_expect(
		demo.get_completed_attack_count() > 0,
		"thornback crawlers did not stop and complete a room attack"
	)
	_expect(
		maximum_active_hit_effect_count > 0,
		"thornback crawlers did not display the presentation-only hit effect"
	)
	demo.queue_free()
	await process_frame
	_finish()


func _are_positions_excavated(
	positions: Array[Vector2],
	mask: DungeonExcavationMask
) -> bool:
	var resolution := mask.get_pixels_per_cell()
	for position in positions:
		var pixel := Vector2i(floor(position * float(resolution)))
		if not mask.is_excavated(pixel):
			return false
	return true


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("THORNBACK_CRAWLER_MAP_TEST_OK")
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)
