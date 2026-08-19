class_name CriticalState
extends RefCounted

var _profile: CriticalProfile
var _consecutive_failures := 0


func _init(profile: CriticalProfile) -> void:
	assert(profile != null, "critical profile is required")
	_profile = profile


func get_profile() -> CriticalProfile:
	return _profile


func get_consecutive_failures() -> int:
	return _consecutive_failures


func record_success() -> void:
	_consecutive_failures = 0


func record_failure() -> void:
	_consecutive_failures += 1
