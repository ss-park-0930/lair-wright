class_name GoblinGuardVsThornbackDemo
extends Node2D

const SPIDER_SCALE := 1.55
const GOBLIN_SCALE := 1.12
const GOBLIN_HIT_DURATION := GoblinGuardSpriteRenderer.HIT_EFFECT_DURATION

var _simulation := GuardEncounterSimulation.new()
var _spider_renderer := ThornbackCrawlerSpriteRenderer.new()
var _goblin_renderer := GoblinGuardSpriteRenderer.new()
var _goblin_hit_remaining := 0.0


func _ready() -> void:
	_simulation.unit_damaged.connect(_on_unit_damaged)
	_setup_encounter()
	get_viewport().size_changed.connect(_setup_encounter)
	queue_redraw()


func _process(delta: float) -> void:
	_simulation.advance(delta)
	_goblin_hit_remaining = maxf(0.0, _goblin_hit_remaining - delta)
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
	_goblin_renderer.draw(
		self,
		goblin_position,
		goblin.get_unit_id(),
		_goblin_block_progress(spider.get_action()),
		_simulation.get_elapsed_time(),
		Vector2.LEFT,
		GOBLIN_SCALE,
		_goblin_hit_remaining / GOBLIN_HIT_DURATION
	)
	_draw_health_bar(goblin_position + Vector2(-72.0, 26.0), goblin)


func _setup_encounter() -> void:
	var viewport_size := get_viewport_rect().size
	var center := viewport_size * 0.5
	_simulation.setup(
		center + Vector2(-350.0, 78.0),
		center + Vector2(255.0, 36.0)
	)
	_goblin_hit_remaining = 0.0
	queue_redraw()


func _draw_room() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#070c0b"), true)
	var room_rect := Rect2(
		Vector2(95.0, 90.0),
		viewport_size - Vector2(190.0, 180.0)
	)
	draw_rect(room_rect, Color("#111b17"), true)
	draw_rect(room_rect, Color("#314037"), false, 8.0)
	for y in range(int(room_rect.position.y + 56.0), int(room_rect.end.y), 58):
		draw_line(
			Vector2(room_rect.position.x, float(y)),
			Vector2(room_rect.end.x, float(y)),
			Color(0.20, 0.28, 0.24, 0.24),
			2.0
		)
	for x in range(int(room_rect.position.x + 82.0), int(room_rect.end.x), 116):
		draw_line(
			Vector2(float(x), room_rect.position.y),
			Vector2(float(x), room_rect.end.y),
			Color(0.13, 0.20, 0.17, 0.20),
			2.0
		)
	var center := viewport_size * 0.5
	draw_circle(
		center + Vector2(40.0, 40.0),
		280.0,
		Color(0.18, 0.08, 0.06, 0.11)
	)


func _draw_unit_shadow(position: Vector2, size: Vector2) -> void:
	draw_set_transform(position + Vector2(0.0, 4.0), 0.0, size)
	draw_circle(Vector2.ZERO, 1.0, Color(0.0, 0.0, 0.0, 0.42))
	draw_set_transform(Vector2.ZERO)


func _draw_health_bar(position: Vector2, unit: BattleUnitState) -> void:
	var health := unit.get_health()
	var health_ratio := health.get_current_health() / health.get_maximum_health()
	var shield_ratio := clampf(
		health.get_shield() / GuardEncounterSimulation.GOBLIN_INITIAL_SHIELD,
		0.0,
		1.0
	)
	var bar_rect := Rect2(position, Vector2(144.0, 9.0))
	draw_rect(bar_rect.grow(2.0), Color("#050706"), true)
	draw_rect(bar_rect, Color("#26302b"), true)
	draw_rect(
		Rect2(
			bar_rect.position,
			Vector2(bar_rect.size.x * health_ratio, bar_rect.size.y)
		),
		Color("#68b45d"),
		true
	)
	if shield_ratio > 0.0:
		draw_rect(
			Rect2(
				bar_rect.position + Vector2(0.0, -6.0),
				Vector2(bar_rect.size.x * shield_ratio, 3.0)
			),
			Color("#6eb9cf"),
			true
		)


func _goblin_block_progress(spider_action: UnitActionState) -> float:
	if spider_action.get_kind() != UnitActionKind.Type.ATTACKING:
		return -1.0
	return spider_action.get_progress()


func _spider_attack_frame_value(spider_action: UnitActionState) -> float:
	if spider_action.get_kind() != UnitActionKind.Type.ATTACKING:
		return 0.60
	var progress := spider_action.get_progress()
	if progress < 0.25:
		return 0.60
	if progress < 0.50:
		return 0.30
	if progress < 0.76:
		return 0.08
	return 1.20


func _on_unit_damaged(event: UnitDamagedEvent) -> void:
	if event.get_target_unit_id() != GuardEncounterSimulation.GOBLIN_UNIT_ID:
		return
	if event.get_applied_damage() <= 0.0:
		return
	_goblin_hit_remaining = GOBLIN_HIT_DURATION
