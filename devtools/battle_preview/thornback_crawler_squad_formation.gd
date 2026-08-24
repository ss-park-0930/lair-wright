class_name ThornbackCrawlerSquadFormation
extends RefCounted


## Returns (trail distance, lateral lane offset) in map-cell units.
static func get_slot(member_count: int, member_index: int) -> Vector2:
	var slots := _get_slots(member_count)
	if member_index < 0 or member_index >= slots.size():
		return Vector2.ZERO
	return slots[member_index]


static func _get_slots(member_count: int) -> Array[Vector2]:
	match member_count:
		2:
			return [
				Vector2(0.0, -0.11),
				Vector2(0.34, 0.11),
			]
		3:
			return [
				Vector2.ZERO,
				Vector2(0.40, -0.14),
				Vector2(0.40, 0.14),
			]
		4:
			return [
				Vector2(0.0, -0.13),
				Vector2(0.0, 0.13),
				Vector2(0.42, -0.13),
				Vector2(0.42, 0.13),
			]
		5:
			return [
				Vector2.ZERO,
				Vector2(0.38, -0.15),
				Vector2(0.38, 0.15),
				Vector2(0.76, -0.15),
				Vector2(0.76, 0.15),
			]
		_:
			return [Vector2.ZERO]
