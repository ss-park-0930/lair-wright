class_name TileBuffAuthoringDefinition
extends RefCounted

## Typed, deterministic definition produced by the four-step map-buff authoring flow.

enum Effect {
	PHYSICAL_ATTACK,
	MAGIC_ATTACK,
	PHYSICAL_DEFENSE,
	MAGIC_DEFENSE,
	ATTACK_SPEED,
	MOVE_SPEED,
}

const ID_PREFIX := "map_buff.authored"

var buff_type: DungeonMapTileBuffType.Value = \
	DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
var effect: Effect = Effect.PHYSICAL_ATTACK
var flat_value := 0
var percentage_value := 0
var duration_seconds := 0
var cooldown_seconds := 0


func get_buff_id() -> StringName:
	var stored_cooldown := maxi(0, cooldown_seconds) if duration_seconds > 0 else 0
	return StringName(
		"%s.%s.%s.flat_%d.percent_%d.seconds_%d.cooldown_%d.v3" % [
		ID_PREFIX,
		_type_token(buff_type),
		_effect_token(effect),
		maxi(0, flat_value),
		clampi(percentage_value, 0, 100),
		maxi(0, duration_seconds),
			stored_cooldown,
		])


func is_increase() -> bool:
	return buff_type in [
		DungeonMapTileBuffType.Value.ALLY_BENEFICIAL,
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL,
	]


func get_effect_label_key() -> StringName:
	var suffix := "INCREASE" if is_increase() else "DECREASE"
	return StringName("DEV_MAP_EDITOR_BUFF_EFFECT_%s_%s" % [
		_effect_token(effect).to_upper(),
		suffix,
	])


static func create(
	selected_type: DungeonMapTileBuffType.Value,
	selected_effect: Effect,
	selected_flat_value: int,
	selected_percentage_value: int,
	selected_duration_seconds: int,
	selected_cooldown_seconds: int
) -> TileBuffAuthoringDefinition:
	var result := TileBuffAuthoringDefinition.new()
	result.buff_type = selected_type
	result.effect = selected_effect
	result.flat_value = maxi(0, selected_flat_value)
	result.percentage_value = clampi(selected_percentage_value, 0, 100)
	result.duration_seconds = maxi(0, selected_duration_seconds)
	result.cooldown_seconds = maxi(0, selected_cooldown_seconds) \
		if result.duration_seconds > 0 else 0
	return result


static func from_buff_id(buff_id: StringName) -> TileBuffAuthoringDefinition:
	var parts := String(buff_id).split(".")
	if parts.size() < 7 or "%s.%s" % [parts[0], parts[1]] != ID_PREFIX:
		return null
	var parsed_type := _parse_type(parts[2])
	var parsed_effect := _parse_effect(parts[3])
	if parsed_type < 0 or parsed_effect < 0:
		return null
	if parts.size() == 9 and parts[8] == "v3":
		var parsed_flat := _parse_prefixed_integer(parts[4], "flat_", -1)
		var parsed_percentage := _parse_prefixed_integer(parts[5], "percent_", -1)
		var parsed_seconds := _parse_prefixed_integer(parts[6], "seconds_", -1)
		var parsed_cooldown := _parse_prefixed_integer(parts[7], "cooldown_", -1)
		if parsed_flat < 0 or parsed_percentage < 0 or parsed_percentage > 100 \
			or parsed_seconds < 0 or parsed_cooldown < 0:
			return null
		return create(
			parsed_type,
			parsed_effect,
			parsed_flat,
			parsed_percentage,
			parsed_seconds,
			parsed_cooldown
		)
	if parts.size() == 8 and parts[7] == "v2":
		var parsed_flat := _parse_prefixed_integer(parts[4], "flat_", -1)
		var parsed_percentage := _parse_prefixed_integer(parts[5], "percent_", -1)
		var parsed_seconds := _parse_prefixed_integer(parts[6], "seconds_", -1)
		if parsed_flat < 0 or parsed_percentage < 0 or parsed_percentage > 100 \
			or parsed_seconds < 0:
			return null
		return create(
			parsed_type,
			parsed_effect,
			parsed_flat,
			parsed_percentage,
			parsed_seconds,
			0
		)
	# Read v1 prototype IDs so maps authored before the dual-value UI remain usable.
	if parts.size() == 7 and parts[6] == "v1":
		var legacy_percentage := _parse_legacy_magnitude(parts[4])
		var legacy_seconds := _parse_legacy_duration(parts[5])
		if legacy_percentage < 0 or legacy_seconds < 0:
			return null
		return create(
			parsed_type,
			parsed_effect,
			0,
			legacy_percentage,
			legacy_seconds,
			0
		)
	return null


static func get_effects(
	selected_type: DungeonMapTileBuffType.Value
) -> PackedInt32Array:
	var result := PackedInt32Array([
		Effect.PHYSICAL_ATTACK,
		Effect.MAGIC_ATTACK,
		Effect.PHYSICAL_DEFENSE,
		Effect.MAGIC_DEFENSE,
		Effect.ATTACK_SPEED,
	])
	if selected_type in [
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL,
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL,
	]:
		result.append(Effect.MOVE_SPEED)
	return result


static func _type_token(value: DungeonMapTileBuffType.Value) -> String:
	match value:
		DungeonMapTileBuffType.Value.ALLY_HARMFUL:
			return "ally_harmful"
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL:
			return "enemy_beneficial"
		DungeonMapTileBuffType.Value.ENEMY_HARMFUL:
			return "enemy_harmful"
		_:
			return "ally_beneficial"


static func _effect_token(value: Effect) -> String:
	match value:
		Effect.MAGIC_ATTACK:
			return "magic_attack"
		Effect.PHYSICAL_DEFENSE:
			return "physical_defense"
		Effect.MAGIC_DEFENSE:
			return "magic_defense"
		Effect.ATTACK_SPEED:
			return "attack_speed"
		Effect.MOVE_SPEED:
			return "move_speed"
		_:
			return "physical_attack"


static func _parse_type(token: String) -> int:
	match token:
		"ally_beneficial":
			return DungeonMapTileBuffType.Value.ALLY_BENEFICIAL
		"ally_harmful":
			return DungeonMapTileBuffType.Value.ALLY_HARMFUL
		"enemy_beneficial":
			return DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL
		"enemy_harmful":
			return DungeonMapTileBuffType.Value.ENEMY_HARMFUL
		_:
			return -1


static func _parse_effect(token: String) -> int:
	for value in PackedInt32Array([
		Effect.PHYSICAL_ATTACK,
		Effect.MAGIC_ATTACK,
		Effect.PHYSICAL_DEFENSE,
		Effect.MAGIC_DEFENSE,
		Effect.ATTACK_SPEED,
		Effect.MOVE_SPEED,
	]):
		if _effect_token(value) == token:
			return value
	return -1


static func _parse_legacy_magnitude(token: String) -> int:
	var value_text := ""
	if token.begins_with("percent_"):
		value_text = token.trim_prefix("percent_")
	elif token.begins_with("flat_"):
		# Legacy prototype IDs are read as percentages after the percentage-only policy.
		value_text = token.trim_prefix("flat_")
	if not value_text.is_valid_int():
		return -1
	var value := value_text.to_int()
	return value if value >= 0 and value <= 100 else -1


static func _parse_legacy_duration(token: String) -> int:
	match token:
		"permanent":
			return 0
		"seconds_30":
			return 30
		"seconds_60":
			return 60
		_:
			return -1


static func _parse_prefixed_integer(token: String, prefix: String, fallback: int) -> int:
	if not token.begins_with(prefix):
		return fallback
	var value_text := token.trim_prefix(prefix)
	return value_text.to_int() if value_text.is_valid_int() else fallback
