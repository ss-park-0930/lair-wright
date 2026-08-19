class_name CriticalResolver
extends RefCounted

var _random_source: RandomSource


func _init(random_source: RandomSource) -> void:
	assert(random_source != null, "random source is required")
	_random_source = random_source


func resolve(state: CriticalState) -> bool:
	assert(state != null, "critical state is required")
	var profile := state.get_profile()
	var attempt_number := state.get_consecutive_failures() + 1
	var effective_chance := minf(1.0, profile.get_proc_constant() * float(attempt_number))
	if _random_source.next_float() < effective_chance:
		state.record_success()
		return true
	state.record_failure()
	return false
