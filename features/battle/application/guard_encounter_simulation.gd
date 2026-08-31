class_name GuardEncounterSimulation
extends RefCounted

signal unit_damaged(event: UnitDamagedEvent)
signal encounter_reset

const SPIDER_UNIT_ID := 1
const GOBLIN_UNIT_ID := 2
const SPIDER_MOVE_SPEED := 170.0
const SPIDER_ATTACK_RANGE := 92.0
const SPIDER_ATTACK_DURATION := 0.72
const SPIDER_IMPACT_PROGRESS := 0.52
const SPIDER_ATTACK_DAMAGE := 12.0
const SPIDER_ATTACK_COOLDOWN := 0.48
const ENCOUNTER_RESET_DELAY := 1.4
const GOBLIN_MAXIMUM_HEALTH := 72.0
const GOBLIN_INITIAL_SHIELD := 18.0

var _spider_unit: BattleUnitState
var _goblin_unit: BattleUnitState
var _spider_start := Vector2.ZERO
var _goblin_position := Vector2.ZERO
var _spider_facing_direction := Vector2.RIGHT
var _attack_cooldown_remaining := 0.0
var _reset_delay_remaining := 0.0
var _elapsed_time := 0.0


## Starts or restarts the small guard encounter at the supplied world positions.
func setup(spider_start: Vector2, goblin_position: Vector2) -> void:
	assert(
		spider_start.distance_squared_to(goblin_position) > 0.0,
		"encounter units require distinct positions"
	)
	_spider_start = spider_start
	_goblin_position = goblin_position
	_reset_units()


## Advances the same stateful simulation used by the demo and automated test.
func advance(delta: float) -> void:
	assert(delta >= 0.0, "encounter delta must not be negative")
	if _spider_unit == null or _goblin_unit == null:
		return
	_elapsed_time += delta
	if _reset_delay_remaining > 0.0:
		_reset_delay_remaining = maxf(0.0, _reset_delay_remaining - delta)
		if _reset_delay_remaining <= 0.0:
			_reset_units()
			encounter_reset.emit()
		return
	if not _goblin_unit.is_active():
		_reset_delay_remaining = ENCOUNTER_RESET_DELAY
		return

	var action := _spider_unit.get_action()
	match action.get_kind():
		UnitActionKind.Type.MOVING:
			_advance_movement(delta)
		UnitActionKind.Type.ATTACKING:
			_advance_attack(delta)
		UnitActionKind.Type.IDLE:
			_advance_cooldown(delta)


func get_spider_unit() -> BattleUnitState:
	return _spider_unit


func get_goblin_unit() -> BattleUnitState:
	return _goblin_unit


func get_spider_facing_direction() -> Vector2:
	return _spider_facing_direction


func get_elapsed_time() -> float:
	return _elapsed_time


func _reset_units() -> void:
	var spider_location := UnitLocationState.new()
	spider_location.place_on_path(&"demo.guard_room", 0.0, _spider_start)
	_spider_unit = BattleUnitState.new(
		SPIDER_UNIT_ID,
		&"monster.common.thornback_crawler",
		UnitFaction.Type.INVADER,
		UnitHealthState.new(48.0),
		spider_location
	)
	_spider_unit.get_action().start(UnitActionKind.Type.MOVING, 0.0)
	_goblin_unit = BattleUnitState.new(
		GOBLIN_UNIT_ID,
		&"unit.goblin_guard",
		UnitFaction.Type.DEFENDER,
		UnitHealthState.new(
			GOBLIN_MAXIMUM_HEALTH,
			-1.0,
			GOBLIN_INITIAL_SHIELD
		),
		UnitLocationState.new(
			UnitLocationKind.Type.GUARD_POINT,
			_goblin_position
		)
	)
	_spider_facing_direction = (_goblin_position - _spider_start).normalized()
	_attack_cooldown_remaining = 0.0
	_reset_delay_remaining = 0.0
	_elapsed_time = 0.0


func _advance_movement(delta: float) -> void:
	var spider_location := _spider_unit.get_location()
	var offset := _goblin_position - spider_location.get_map_position()
	if offset.length() <= SPIDER_ATTACK_RANGE:
		_spider_unit.get_action().start(
			UnitActionKind.Type.ATTACKING,
			SPIDER_ATTACK_DURATION,
			GOBLIN_UNIT_ID
		)
		return
	_spider_facing_direction = offset.normalized()
	var travel_distance := minf(
		SPIDER_MOVE_SPEED * delta,
		maxf(0.0, offset.length() - SPIDER_ATTACK_RANGE)
	)
	spider_location.move_along_path(
		spider_location.get_route_distance() + travel_distance,
		spider_location.get_map_position()
			+ _spider_facing_direction * travel_distance
	)


func _advance_attack(delta: float) -> void:
	var action := _spider_unit.get_action()
	action.advance(delta)
	if not action.was_impact_resolved() \
			and action.get_progress() >= SPIDER_IMPACT_PROGRESS:
		_resolve_spider_impact(action)
	if action.is_complete():
		action.return_to_idle()
		_attack_cooldown_remaining = SPIDER_ATTACK_COOLDOWN


func _resolve_spider_impact(action: UnitActionState) -> void:
	action.mark_impact_resolved()
	var applied_damage := _goblin_unit.apply_damage(SPIDER_ATTACK_DAMAGE)
	if applied_damage <= 0.0:
		return
	unit_damaged.emit(UnitDamagedEvent.new(
		SPIDER_UNIT_ID,
		GOBLIN_UNIT_ID,
		applied_damage
	))


func _advance_cooldown(delta: float) -> void:
	_attack_cooldown_remaining = maxf(
		0.0,
		_attack_cooldown_remaining - delta
	)
	if _attack_cooldown_remaining <= 0.0:
		_spider_unit.get_action().start(
			UnitActionKind.Type.ATTACKING,
			SPIDER_ATTACK_DURATION,
			GOBLIN_UNIT_ID
		)
