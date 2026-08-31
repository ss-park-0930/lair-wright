class_name GoblinGuardDefeatEncounterDemo
extends GoblinGuardVsSpiderStableDemo

var _defeat_goblin_renderer := GoblinGuardDefeatSpriteRenderer.new()
var _goblin_defeat_elapsed := 0.0


func _ready() -> void:
	_simulation.unit_damaged.connect(_on_unit_damaged)
	_simulation.encounter_reset.connect(_on_encounter_reset)
	_setup_encounter()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	queue_redraw()


func _process(delta: float) -> void:
	_simulation.advance(delta)
	_goblin_hit_remaining = maxf(0.0, _goblin_hit_remaining - delta)
	var goblin := _simulation.get_goblin_unit()
	if goblin != null and goblin.get_action().get_kind() \
			== UnitActionKind.Type.DEFEATED:
		_goblin_defeat_elapsed = minf(
			GoblinGuardDefeatSpriteRenderer.DEFEATED_ANIMATION_DURATION,
			_goblin_defeat_elapsed + delta
		)
	else:
		_goblin_defeat_elapsed = 0.0
	queue_redraw()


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
	var goblin_action := goblin.get_action()
	var goblin_action_progress := goblin_action.get_progress()
	if goblin_action.get_kind() == UnitActionKind.Type.DEFEATED:
		goblin_action_progress = _goblin_defeat_elapsed \
			/ GoblinGuardDefeatSpriteRenderer.DEFEATED_ANIMATION_DURATION
	_defeat_goblin_renderer.draw(
		self,
		goblin_position,
		goblin.get_unit_id(),
		goblin_action.get_kind(),
		goblin_action_progress,
		0.0,
		_simulation.get_elapsed_time(),
		Vector2.LEFT,
		GOBLIN_SCALE,
		_goblin_hit_remaining / GOBLIN_HIT_DURATION
	)
	_draw_health_bar(goblin_position + Vector2(-72.0, 26.0), goblin)


func _on_encounter_reset() -> void:
	_goblin_defeat_elapsed = 0.0
