class_name DifficultyScaler
extends RefCounted

const _LOW_DIFFICULTY := 1
const _BASE_DIFFICULTY := 35
const _HIGH_DIFFICULTY := 100


func get_multipliers(difficulty: DifficultyLevel) -> DifficultyMultipliers:
	assert(difficulty != null, "difficulty is required")
	var value := difficulty.get_value()
	return DifficultyMultipliers.new(
		_interpolate(value, 0.60, 1.00, 1.35),
		_interpolate(value, 0.63, 1.00, 1.55),
		_interpolate(value, 0.60, 1.00, 1.50),
		_interpolate(value, 0.88, 1.00, 1.15),
		_interpolate(value, 1.30, 1.00, 0.78)
	)


func _interpolate(value: int, low: float, baseline: float, high: float) -> float:
	if value <= _BASE_DIFFICULTY:
		var low_weight := float(value - _LOW_DIFFICULTY) / float(_BASE_DIFFICULTY - _LOW_DIFFICULTY)
		return lerpf(low, baseline, low_weight)
	var high_weight := float(value - _BASE_DIFFICULTY) / float(_HIGH_DIFFICULTY - _BASE_DIFFICULTY)
	return lerpf(baseline, high, high_weight)
