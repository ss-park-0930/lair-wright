class_name CharacterDefinition
extends RefCounted

var _id: StringName
var _display_name_key: StringName
var _role: CharacterRole.Type
var _maximum_health: float
var _base_damage: float
var _attack_cooldown: float
var _block_capacity: int
var _attack_range: float
var _critical_profile: CriticalProfile


func _init(
	id: StringName,
	display_name_key: StringName,
	role: CharacterRole.Type,
	maximum_health: float,
	base_damage: float,
	attack_cooldown: float,
	block_capacity: int,
	attack_range: float,
	critical_profile: CriticalProfile
) -> void:
	assert(not id.is_empty(), "character id is required")
	assert(not display_name_key.is_empty(), "character display name key is required")
	assert(maximum_health > 0.0, "maximum health must be positive")
	assert(base_damage >= 0.0, "base damage must not be negative")
	assert(attack_cooldown > 0.0, "attack cooldown must be positive")
	assert(block_capacity >= 0, "block capacity must not be negative")
	assert(attack_range >= 0.0, "attack range must not be negative")
	assert(critical_profile != null, "critical profile is required")
	_id = id
	_display_name_key = display_name_key
	_role = role
	_maximum_health = maximum_health
	_base_damage = base_damage
	_attack_cooldown = attack_cooldown
	_block_capacity = block_capacity
	_attack_range = attack_range
	_critical_profile = critical_profile


func get_id() -> StringName:
	return _id


func get_display_name_key() -> StringName:
	return _display_name_key


func get_role() -> CharacterRole.Type:
	return _role


func get_maximum_health() -> float:
	return _maximum_health


func get_base_damage() -> float:
	return _base_damage


func get_attack_cooldown() -> float:
	return _attack_cooldown


func get_block_capacity() -> int:
	return _block_capacity


func get_attack_range() -> float:
	return _attack_range


func get_critical_profile() -> CriticalProfile:
	return _critical_profile
