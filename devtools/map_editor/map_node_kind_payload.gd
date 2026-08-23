class_name MapNodeKindPayload
extends RefCounted

var _kind: DungeonMapGraphNodeKind.Value


func _init(kind: DungeonMapGraphNodeKind.Value) -> void:
	assert(kind in [
		DungeonMapGraphNodeKind.Value.ENTRANCE,
		DungeonMapGraphNodeKind.Value.HERO_GUARD,
		DungeonMapGraphNodeKind.Value.NEST,
		DungeonMapGraphNodeKind.Value.FACILITY,
	], "special node kind is invalid")
	_kind = kind


func get_kind() -> DungeonMapGraphNodeKind.Value:
	return _kind
