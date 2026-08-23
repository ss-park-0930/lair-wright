class_name RoomSlotDefinition
extends Resource

var _id: StringName
var _display_name_key: StringName
var _node_index: int
var _is_fixed: bool
var _allowed_capacities: PackedInt32Array
var _default_capacity: int


func _init(
	id: StringName,
	display_name_key: StringName,
	node_index: int,
	is_fixed: bool,
	allowed_capacities: PackedInt32Array,
	default_capacity: int
) -> void:
	assert(not id.is_empty(), "room slot id is required")
	assert(not display_name_key.is_empty(), "room slot display name key is required")
	assert(node_index >= 0, "room slot node index must not be negative")
	assert(not allowed_capacities.is_empty(), "room slot must allow at least one capacity")
	assert(default_capacity in allowed_capacities, "default capacity must be allowed")
	for capacity in allowed_capacities:
		assert(capacity in [1, 3, 5], "room capacity must be 1, 3, or 5")
	_id = id
	_display_name_key = display_name_key
	_node_index = node_index
	_is_fixed = is_fixed
	_allowed_capacities = allowed_capacities.duplicate()
	_default_capacity = default_capacity


func get_id() -> StringName:
	return _id


func get_display_name_key() -> StringName:
	return _display_name_key


func get_node_index() -> int:
	return _node_index


func is_fixed() -> bool:
	return _is_fixed


func get_allowed_capacities() -> PackedInt32Array:
	return _allowed_capacities.duplicate()


func get_default_capacity() -> int:
	return _default_capacity
