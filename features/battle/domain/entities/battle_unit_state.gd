class_name BattleUnitState
extends RefCounted

var _unit_id: int
var _definition_id: StringName
var _faction: UnitFaction.Type
var _life_state := UnitLifeState.Type.ACTIVE
var _health: UnitHealthState
var _location: UnitLocationState
var _action := UnitActionState.new()
var _statuses := UnitStatusCollectionState.new()


func _init(
	unit_id: int,
	definition_id: StringName,
	faction: UnitFaction.Type,
	health: UnitHealthState,
	location: UnitLocationState
) -> void:
	assert(unit_id > 0, "battle unit id must be positive")
	assert(not definition_id.is_empty(), "battle unit definition id is required")
	assert(health != null, "battle unit health state is required")
	assert(location != null, "battle unit location state is required")
	_unit_id = unit_id
	_definition_id = definition_id
	_faction = faction
	_health = health
	_location = location


func get_unit_id() -> int:
	return _unit_id


func get_definition_id() -> StringName:
	return _definition_id


func get_faction() -> UnitFaction.Type:
	return _faction


func get_life_state() -> UnitLifeState.Type:
	return _life_state


func get_health() -> UnitHealthState:
	return _health


func get_location() -> UnitLocationState:
	return _location


func get_action() -> UnitActionState:
	return _action


func get_statuses() -> UnitStatusCollectionState:
	return _statuses


func is_active() -> bool:
	return _life_state == UnitLifeState.Type.ACTIVE


## Applies already-resolved damage. Callers emit a hit event only when this returns above zero.
func apply_damage(amount: float) -> float:
	assert(amount >= 0.0, "damage must not be negative")
	if not is_active():
		return 0.0
	var applied_damage := _health.apply_damage(amount)
	if applied_damage > 0.0 and _health.is_depleted():
		_life_state = UnitLifeState.Type.DEFEATED
		_action.start(UnitActionKind.Type.DEFEATED, 0.0)
	return applied_damage


func heal(amount: float) -> float:
	assert(amount >= 0.0, "healing must not be negative")
	if not is_active():
		return 0.0
	return _health.heal(amount)


func mark_escaped() -> bool:
	if not is_active():
		return false
	_life_state = UnitLifeState.Type.ESCAPED
	return true


func mark_removed() -> void:
	_life_state = UnitLifeState.Type.REMOVED
