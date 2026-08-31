class_name BattleCombatantState
extends RefCounted

var _unit: BattleUnitState
var _squad_id: StringName
var _combat_profile: BattleCombatProfile
var _attack_cooldown_remaining := 0.0
var _facing_direction := Vector2.RIGHT


func _init(
	unit: BattleUnitState,
	squad_id: StringName,
	combat_profile: BattleCombatProfile
) -> void:
	assert(unit != null, "combatant unit is required")
	assert(not squad_id.is_empty(), "combatant squad id is required")
	assert(combat_profile != null, "combatant profile is required")
	_unit = unit
	_squad_id = squad_id
	_combat_profile = combat_profile


func get_unit() -> BattleUnitState:
	return _unit


func get_squad_id() -> StringName:
	return _squad_id


func get_combat_profile() -> BattleCombatProfile:
	return _combat_profile


func get_attack_cooldown_remaining() -> float:
	return _attack_cooldown_remaining


func set_attack_cooldown(duration: float) -> void:
	assert(duration >= 0.0, "combatant cooldown must not be negative")
	_attack_cooldown_remaining = duration


func advance_attack_cooldown(delta: float) -> void:
	assert(delta >= 0.0, "combatant cooldown delta must not be negative")
	_attack_cooldown_remaining = maxf(
		0.0,
		_attack_cooldown_remaining - delta
	)


func get_facing_direction() -> Vector2:
	return _facing_direction


func face(direction: Vector2) -> void:
	if direction.length_squared() > 0.000001:
		_facing_direction = direction.normalized()
