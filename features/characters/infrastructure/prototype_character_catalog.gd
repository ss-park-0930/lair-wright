class_name PrototypeCharacterCatalog
extends CharacterCatalog

var _definitions: Array[CharacterDefinition] = []


func _init() -> void:
	_definitions = [
		_create(&"rock_jaw", &"CHAR_ROCK_JAW", CharacterRole.Type.TANK, 230.0, 8.0, 1.15, 2, 0.08),
		_create(&"red_claw", &"CHAR_RED_CLAW", CharacterRole.Type.MELEE, 125.0, 18.0, 0.85, 1, 0.11),
		_create(&"sprout_priest", &"CHAR_SPROUT_PRIEST", CharacterRole.Type.HEALER, 95.0, 0.0, 1.65, 0, 0.0),
		_create(&"ash_eye", &"CHAR_ASH_EYE", CharacterRole.Type.ARCHER, 90.0, 13.0, 0.72, 0, 0.36),
		_create(&"rune_flame", &"CHAR_RUNE_FLAME", CharacterRole.Type.MAGE, 82.0, 24.0, 1.55, 0, 0.29),
		_create(&"long_ear", &"CHAR_LONG_EAR", CharacterRole.Type.ARCHER, 90.0, 13.0, 0.72, 0, 0.36),
		_create(&"converted_marksman", &"CHAR_CONVERTED_MARKSMAN", CharacterRole.Type.ARCHER, 88.0, 15.0, 0.78, 0, 0.36),
	]


func get_definition(character_id: StringName) -> CharacterDefinition:
	for definition in _definitions:
		if definition.get_id() == character_id:
			return definition
	assert(false, "unknown character id: %s" % character_id)
	return null


func has_definition(character_id: StringName) -> bool:
	for definition in _definitions:
		if definition.get_id() == character_id:
			return true
	return false


func _create(
	id: StringName,
	display_name_key: StringName,
	role: CharacterRole.Type,
	maximum_health: float,
	base_damage: float,
	attack_cooldown: float,
	block_capacity: int,
	attack_range: float
) -> CharacterDefinition:
	var critical_profile := CriticalProfile.new()
	if role == CharacterRole.Type.HEALER:
		critical_profile = CriticalProfile.new(0.0, CriticalProfile.DEFAULT_DAMAGE_MULTIPLIER)
	return CharacterDefinition.new(
		id,
		display_name_key,
		role,
		maximum_health,
		base_damage,
		attack_cooldown,
		block_capacity,
		attack_range,
		critical_profile
	)
