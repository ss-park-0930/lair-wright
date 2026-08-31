class_name BattleSetup
extends RefCounted

var _room_id: StringName
var _random_seed: int
var _squads: Array[BattleSquadSetup] = []


func _init(
	room_id: StringName,
	random_seed: int,
	squads: Array[BattleSquadSetup]
) -> void:
	assert(not room_id.is_empty(), "battle room id is required")
	assert(squads.size() >= 2, "battle setup requires at least two squads")
	_room_id = room_id
	_random_seed = random_seed
	var unit_ids: Array[int] = []
	var squad_ids: Array[StringName] = []
	for squad in squads:
		assert(squad != null, "battle setup squad is required")
		assert(
			not squad_ids.has(squad.get_squad_id()),
			"battle setup squad ids must be unique"
		)
		squad_ids.append(squad.get_squad_id())
		for member in squad.get_members():
			assert(
				not unit_ids.has(member.get_unit_id()),
				"battle setup unit ids must be globally unique"
			)
			unit_ids.append(member.get_unit_id())
		_squads.append(squad)


func get_room_id() -> StringName:
	return _room_id


func get_random_seed() -> int:
	return _random_seed


func get_squads() -> Array[BattleSquadSetup]:
	var result: Array[BattleSquadSetup] = []
	result.append_array(_squads)
	return result
