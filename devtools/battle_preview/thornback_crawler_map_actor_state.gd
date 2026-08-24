class_name ThornbackCrawlerMapActorState
extends RefCounted

var enemy_id: int
var squad: ThornbackCrawlerMapSquadState
var member_index: int
var map_position := Vector2.ZERO
var movement_direction := Vector2.RIGHT
var visible := false


func _init(
	actor_id: int,
	owner_squad: ThornbackCrawlerMapSquadState,
	formation_member_index: int
) -> void:
	assert(owner_squad != null, "map-test actor requires a squad")
	assert(formation_member_index >= 0, "formation member index must not be negative")
	enemy_id = actor_id
	squad = owner_squad
	member_index = formation_member_index
	map_position = squad.sample_position(0.0)


func is_visible() -> bool:
	return visible


func is_attacking() -> bool:
	return visible and squad.is_attacking()
