class_name BattleSquadSetup
extends RefCounted

var _squad_id: StringName
var _faction: UnitFaction.Type
var _members: Array[BattleUnitSpawn] = []


func _init(
	squad_id: StringName,
	faction: UnitFaction.Type,
	members: Array[BattleUnitSpawn]
) -> void:
	assert(not squad_id.is_empty(), "battle squad id is required")
	assert(not members.is_empty(), "battle squad requires at least one member")
	_squad_id = squad_id
	_faction = faction
	for member in members:
		assert(member != null, "battle squad member is required")
		for existing in _members:
			assert(
				existing.get_unit_id() != member.get_unit_id(),
				"battle squad unit ids must be unique"
			)
		_members.append(member)


func get_squad_id() -> StringName:
	return _squad_id


func get_faction() -> UnitFaction.Type:
	return _faction


func get_members() -> Array[BattleUnitSpawn]:
	var result: Array[BattleUnitSpawn] = []
	result.append_array(_members)
	return result
