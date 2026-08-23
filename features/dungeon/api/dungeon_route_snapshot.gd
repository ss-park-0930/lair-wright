class_name DungeonRouteSnapshot
extends RefCounted

var _id: StringName
var _node_indices: PackedInt32Array
var _travel_cost: float


func _init(id: StringName, node_indices: PackedInt32Array, travel_cost: float) -> void:
	assert(not id.is_empty(), "route id is required")
	assert(node_indices.size() >= 2, "route requires at least two nodes")
	assert(travel_cost > 0.0, "route travel cost must be positive")
	_id = id
	_node_indices = node_indices.duplicate()
	_travel_cost = travel_cost


func get_id() -> StringName:
	return _id


func get_node_indices() -> PackedInt32Array:
	return _node_indices.duplicate()


func get_travel_cost() -> float:
	return _travel_cost
