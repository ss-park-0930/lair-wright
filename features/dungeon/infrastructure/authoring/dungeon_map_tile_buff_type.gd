class_name DungeonMapTileBuffType
extends RefCounted

## A tile buff is classified by both its target faction and whether it helps that faction.
enum Value {
	ALLY_BENEFICIAL,
	ALLY_HARMFUL,
	ENEMY_BENEFICIAL,
	ENEMY_HARMFUL,
}


static func is_valid(value: int) -> bool:
	return value >= Value.ALLY_BENEFICIAL and value <= Value.ENEMY_HARMFUL
