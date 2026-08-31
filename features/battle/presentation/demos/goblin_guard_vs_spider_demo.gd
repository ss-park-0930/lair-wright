class_name GoblinGuardVsSpiderDemo
extends GoblinGuardFullEncounterDemoFixed

var _action_spider_renderer := ThornbackCrawlerActionSpriteRenderer.new()


func _draw() -> void:
	_draw_room()
	var spider := _simulation.get_spider_unit()
	var goblin := _simulation.get_goblin_unit()
	if spider == null or goblin == null:
		return
	var spider_position := spider.get_location().get_map_position()
	var goblin_position := goblin.get_location().get_map_position()
	var facing_direction := _simulation.get_spider_facing_direction()
	_draw_unit_shadow(spider_position, Vector2(64.0, 19.0))
	_draw_unit_shadow(goblin_position, Vector2(70.0, 21.0))
	_action_spider_renderer.draw(
		self,
		spider_position,
		spider.get_unit_id(),
		spider.get_action().get_kind(),
		spider.get_action().get_progress(),
		_simulation.get_elapsed_time(),
		facing_direction,
		SPIDER_SCALE
	)
	_action_goblin_renderer.draw(
		self,
		goblin_position,
		goblin.get_unit_id(),
		goblin.get_action().get_kind(),
		goblin.get_action().get_progress(),
		0.0,
		_simulation.get_elapsed_time(),
		Vector2.LEFT,
		GOBLIN_SCALE,
		_goblin_hit_remaining / GOBLIN_HIT_DURATION
	)
	_draw_health_bar(goblin_position + Vector2(-72.0, 26.0), goblin)


func _setup_encounter() -> void:
	var center := get_viewport_rect().size * 0.5
	_simulation.setup(
		center + Vector2(-120.0, 70.0),
		center + Vector2(190.0, 36.0)
	)
	_goblin_hit_remaining = 0.0
	queue_redraw()
