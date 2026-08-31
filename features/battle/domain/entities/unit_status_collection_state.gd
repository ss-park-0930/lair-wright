class_name UnitStatusCollectionState
extends RefCounted

var _states: Array[UnitStatusState] = []


func get_all() -> Array[UnitStatusState]:
	return _states.duplicate()


func get_by_id(definition_id: StringName) -> UnitStatusState:
	for state in _states:
		if state.get_definition_id() == definition_id:
			return state
	return null


func has(definition_id: StringName) -> bool:
	return get_by_id(definition_id) != null


## Adds a new status record. Stacking and refresh policies must resolve duplicates first.
func add(state: UnitStatusState) -> void:
	assert(state != null, "status state is required")
	assert(
		not has(state.get_definition_id()),
		"duplicate status requires an explicit stacking policy"
	)
	_states.append(state)


func remove_by_id(definition_id: StringName) -> bool:
	for index in range(_states.size()):
		if _states[index].get_definition_id() == definition_id:
			_states.remove_at(index)
			return true
	return false


func advance(delta: float) -> void:
	assert(delta >= 0.0, "status collection delta must not be negative")
	for index in range(_states.size() - 1, -1, -1):
		_states[index].advance(delta)
		if _states[index].is_expired():
			_states.remove_at(index)
