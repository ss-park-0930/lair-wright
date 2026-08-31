class_name BattleUnitSpawn
extends RefCounted

var _unit_id: int
var _definition_id: StringName
var _maximum_health: float
var _initial_shield: float
var _position: Vector2
var _combat_profile: BattleCombatProfile


func _init(
	unit_id: int,
	definition_id: StringName,
	maximum_health: float,
	initial_shield: float,
	position: Vector2,
	combat_profile: BattleCombatProfile
) -> void:
	assert(unit_id > 0, "spawn unit id must be positive")
	assert(not definition_id.is_empty(), "spawn definition id is required")
	assert(maximum_health > 0.0, "spawn maximum health must be positive")
	assert(initial_shield >= 0.0, "spawn initial shield must not be negative")
	assert(combat_profile != null, "spawn combat profile is required")
	_unit_id = unit_id
	_definition_id = definition_id
	_maximum_health = maximum_health
	_initial_shield = initial_shield
	_position = position
	_combat_profile = combat_profile


func get_unit_id() -> int:
	return _unit_id


func get_definition_id() -> StringName:
	return _definition_id


func get_maximum_health() -> float:
	return _maximum_health


func get_initial_shield() -> float:
	return _initial_shield


func get_position() -> Vector2:
	return _position


func get_combat_profile() -> BattleCombatProfile:
	return _combat_profile
