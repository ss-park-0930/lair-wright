class_name DungeonMapGraphEdgeDocument
extends Resource

@export var from_node_id: StringName
@export var to_node_id: StringName
@export var travel_cost: float = 1.0


func duplicate_document() -> DungeonMapGraphEdgeDocument:
	var result := DungeonMapGraphEdgeDocument.new()
	result.from_node_id = from_node_id
	result.to_node_id = to_node_id
	result.travel_cost = travel_cost
	return result
