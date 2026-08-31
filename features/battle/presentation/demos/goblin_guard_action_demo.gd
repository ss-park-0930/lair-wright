class_name GoblinGuardActionDemo
extends Node2D

enum Phase { IDLE, MOVING_OUT, ATTACKING, MOVING_BACK }

const IDLE_DURATION := 1.5
const MOVE_DURATION := 1.6
const ATTACK_DURATION := 0.78
const WALK_STRIDE_DISTANCE := 44.0
const GOBLIN_SCALE := 1.2

var _renderer := GoblinGuardActionSpriteRenderer.new()
var _unit: BattleUnitState
var _phase := Phase.IDLE
var _phase_time := 0.0
var _elapsed_time := 0.0
var _movement_cycle := 0.0
var _start_position := Vector2.ZERO
var _attack_position := Vector2.ZERO
var _facing_direction := Vector2.RIGHT


func _ready() -> void:
	_setup_preview()
	get_viewport().size_changed.connect(_setup_preview)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed_time += delta
	_phase_time += delta
	match _phase:
		Phase.IDLE:
			if _phase_time >= IDLE_DURATION:
				_start_movement(Phase.MOVING_OUT, Vector2.RIGHT)
		Phase.MOVING_OUT:
			_advance_movement(delta, _attack_position, Phase.ATTACKING)
		Phase.ATTACKING:
			_advance_attack(delta)
		Phase.MOVING_BACK:
			_advance_movement(delta, _start_position, Phase.IDLE)
	queue_redraw()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#080e0c"), true)
	var floor_rect := Rect2(
		Vector2(100.0, 120.0),
		viewport_size - Vector2(200.0, 240.0)
	)
	draw_rect(floor_rect, Color("#14211b"), true)
	draw_rect(floor_rect, Color("#35463b"), false, 7.0)
	draw_line(
		_start_position + Vector2(0.0, 12.0),
		_attack_position + Vector2(0.0, 12.0),
		Color(0.35, 0.20, 0.15, 0.38),
		24.0,
		true
	)
	if _unit == null:
		return
	var position := _unit.get_location().get_map_position()
	draw_set_transform(position + Vector2(0.0, 5.0), 0.0, Vector2(72.0, 20.0))
	draw_circle(Vector2.ZERO, 1.0, Color(0.0, 0.0, 0.0, 0.43))
	draw_set_transform(Vector2.ZERO)
	_renderer.draw(
		self,
		position,
		_unit.get_unit_id(),
		_unit.get_action().get_kind(),
		_unit.get_action().get_progress(),
		_movement_cycle,
		_elapsed_time,
		_facing_direction,
		GOBLIN_SCALE
	)


func _setup_preview() -> void:
	var center := get_viewport_rect().size * 0.5
	_start_position = center + Vector2(-190.0, 75.0)
	_attack_position = center + Vector2(135.0, 75.0)
	_unit = BattleUnitState.new(
		GuardEncounterSimulation.GOBLIN_UNIT_ID,
		&"unit.goblin_guard",
		UnitFaction.Type.DEFENDER,
		UnitHealthState.new(GuardEncounterSimulation.GOBLIN_MAXIMUM_HEALTH),
		UnitLocationState.new(
			UnitLocationKind.Type.ROOM,
			_start_position
		)
	)
	_phase = Phase.IDLE
	_phase_time = 0.0
	_movement_cycle = 0.0
	_facing_direction = Vector2.RIGHT
	_unit.get_action().return_to_idle()
	queue_redraw()


func _start_movement(next_phase: Phase, direction: Vector2) -> void:
	_phase = next_phase
	_phase_time = 0.0
	_facing_direction = direction.normalized()
	_unit.get_action().start(UnitActionKind.Type.MOVING, MOVE_DURATION)


func _advance_movement(
	delta: float,
	target_position: Vector2,
	next_phase: Phase
) -> void:
	var action := _unit.get_action()
	action.advance(delta)
	var current_position := _unit.get_location().get_map_position()
	var offset := target_position - current_position
	var remaining_time := maxf(MOVE_DURATION - action.get_elapsed_time(), delta)
	var travel_distance := minf(offset.length(), offset.length() * delta / remaining_time)
	if offset.length_squared() > 0.000001:
		_facing_direction = offset.normalized()
		current_position += _facing_direction * travel_distance
		_movement_cycle += travel_distance / WALK_STRIDE_DISTANCE
		_unit.get_location().place_in_room(&"demo.guard_room", current_position)
	if not action.is_complete():
		return
	_unit.get_location().place_in_room(&"demo.guard_room", target_position)
	_phase_time = 0.0
	if next_phase == Phase.ATTACKING:
		_phase = Phase.ATTACKING
		_facing_direction = Vector2.RIGHT
		action.start(
			UnitActionKind.Type.ATTACKING,
			ATTACK_DURATION,
			GuardEncounterSimulation.SPIDER_UNIT_ID
		)
	else:
		_phase = Phase.IDLE
		action.return_to_idle()


func _advance_attack(delta: float) -> void:
	var action := _unit.get_action()
	action.advance(delta)
	if not action.is_complete():
		return
	_start_movement(Phase.MOVING_BACK, Vector2.LEFT)
