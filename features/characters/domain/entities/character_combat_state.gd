class_name CharacterCombatState
extends RefCounted

const MAXIMUM_COMBAT_LEVEL := 20

var room_index: int
var current_health: float
var attack_timer: float
var level := 1
var experience := 0
var next_level_experience := 5
var reposition_cooldown := 0.0
var flash_duration := 0.0

var _definition: CharacterDefinition
var _critical_state: CriticalState
var _alive := true


func _init(definition: CharacterDefinition, initial_room_index: int, initial_attack_timer: float = 0.0) -> void:
	assert(definition != null, "character definition is required")
	assert(initial_room_index >= 0, "initial room index must not be negative")
	_definition = definition
	room_index = initial_room_index
	current_health = definition.get_maximum_health()
	attack_timer = initial_attack_timer
	_critical_state = CriticalState.new(definition.get_critical_profile())


func get_definition() -> CharacterDefinition:
	return _definition


func get_critical_state() -> CriticalState:
	return _critical_state


func set_critical_profile(profile: CriticalProfile) -> void:
	assert(profile != null, "critical profile is required")
	_critical_state = CriticalState.new(profile)


func is_alive() -> bool:
	return _alive


func reset_for_stage(initial_attack_timer: float) -> void:
	current_health = _definition.get_maximum_health()
	attack_timer = initial_attack_timer
	level = 1
	experience = 0
	next_level_experience = 5
	reposition_cooldown = 0.0
	flash_duration = 0.0
	_alive = true
	_critical_state = CriticalState.new(_definition.get_critical_profile())


func receive_damage(amount: float) -> bool:
	assert(amount >= 0.0, "damage must not be negative")
	if not _alive:
		return false
	current_health = maxf(0.0, current_health - amount)
	flash_duration = 0.18
	if current_health > 0.0:
		return false
	_alive = false
	return true


func heal(amount: float) -> void:
	assert(amount >= 0.0, "healing must not be negative")
	if not _alive:
		return
	current_health = minf(_definition.get_maximum_health(), current_health + amount)


func add_experience(amount: int) -> Array[int]:
	assert(amount >= 0, "experience must not be negative")
	var gained_levels: Array[int] = []
	experience += amount
	while experience >= next_level_experience and level < MAXIMUM_COMBAT_LEVEL:
		experience -= next_level_experience
		level += 1
		next_level_experience = 7 + level * 3
		gained_levels.append(level)
	return gained_levels
