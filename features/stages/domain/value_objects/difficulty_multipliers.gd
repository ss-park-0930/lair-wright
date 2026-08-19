class_name DifficultyMultipliers
extends RefCounted

var _enemy_count: float
var _enemy_health: float
var _enemy_attack: float
var _enemy_speed: float
var _spawn_window: float


func _init(
	enemy_count: float,
	enemy_health: float,
	enemy_attack: float,
	enemy_speed: float,
	spawn_window: float
) -> void:
	assert(enemy_count > 0.0, "enemy count multiplier must be positive")
	assert(enemy_health > 0.0, "enemy health multiplier must be positive")
	assert(enemy_attack > 0.0, "enemy attack multiplier must be positive")
	assert(enemy_speed > 0.0, "enemy speed multiplier must be positive")
	assert(spawn_window > 0.0, "spawn window multiplier must be positive")
	_enemy_count = enemy_count
	_enemy_health = enemy_health
	_enemy_attack = enemy_attack
	_enemy_speed = enemy_speed
	_spawn_window = spawn_window


func get_enemy_count() -> float:
	return _enemy_count


func get_enemy_health() -> float:
	return _enemy_health


func get_enemy_attack() -> float:
	return _enemy_attack


func get_enemy_speed() -> float:
	return _enemy_speed


func get_spawn_window() -> float:
	return _spawn_window
