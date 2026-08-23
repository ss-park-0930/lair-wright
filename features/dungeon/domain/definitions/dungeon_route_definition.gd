class_name DungeonRouteDefinition
extends Resource

var _id: StringName
var _display_name_key: StringName
var _node_indices: PackedInt32Array


func _init(id: StringName, display_name_key: StringName, node_indices: PackedInt32Array) -> void:
	assert(not id.is_empty(), "route id is required")
	assert(not display_name_key.is_empty(), "route display name key is required")
	assert(node_indices.size() >= 2, "route must contain at least two nodes")
	_id = id
	_display_name_key = display_name_key
	_node_indices = node_indices.duplicate()


func get_id() -> StringName:
	return _id


func get_display_name_key() -> StringName:
	return _display_name_key


func get_node_indices() -> PackedInt32Array:
	return _node_indices.duplicate()
