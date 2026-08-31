class_name UnitHealthState
extends RefCounted

var _maximum_health: float
var _current_health: float
var _shield: float


func _init(
	maximum_health: float,
	initial_health: float = -1.0,
	initial_shield: float = 0.0
) -> void:
	assert(maximum_health > 0.0, "maximum health must be positive")
	assert(
		initial_health < 0.0 or initial_health <= maximum_health,
		"initial health must not exceed maximum health"
	)
	assert(initial_shield >= 0.0, "initial shield must not be negative")
	_maximum_health = maximum_health
	_current_health = maximum_health if initial_health < 0.0 else initial_health
	_shield = initial_shield


func get_maximum_health() -> float:
	return _maximum_health


func get_current_health() -> float:
	return _current_health


func get_shield() -> float:
	return _shield


func is_depleted() -> bool:
	return _current_health <= 0.0


## Applies raw resolved damage and returns the amount absorbed by health or shield.
func apply_damage(amount: float) -> float:
	assert(amount >= 0.0, "damage must not be negative")
	var remaining_damage := amount
	var shield_damage := minf(_shield, remaining_damage)
	_shield -= shield_damage
	remaining_damage -= shield_damage
	var health_damage := minf(_current_health, remaining_damage)
	_current_health -= health_damage
	return shield_damage + health_damage


## Heals health without reviving a depleted unit and returns the restored amount.
func heal(amount: float) -> float:
	assert(amount >= 0.0, "healing must not be negative")
	if is_depleted():
		return 0.0
	var previous_health := _current_health
	_current_health = minf(_maximum_health, _current_health + amount)
	return _current_health - previous_health


func add_shield(amount: float) -> void:
	assert(amount >= 0.0, "shield amount must not be negative")
	_shield += amount


func clear_shield() -> void:
	_shield = 0.0
