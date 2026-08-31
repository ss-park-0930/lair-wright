class_name GoblinGuardFullEncounterDemo
extends GoblinGuardVsThornbackDemo

var _action_goblin_renderer := GoblinGuardActionSpriteRenderer.new()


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
	_spider_renderer.draw(
		self,
		spider_position,
		spider.get_unit_id(),
		spider.get_action().get_kind() == UnitActionKind.Type.ATTACKING,
		_spider_attack_frame_value(spider.get_action()),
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
