class_name GodotRandomSourceAdapter
extends RandomSource

var _generator: RandomNumberGenerator


func _init(generator: RandomNumberGenerator) -> void:
	assert(generator != null, "random number generator is required")
	_generator = generator


func next_float() -> float:
	return _generator.randf()


func next_int(minimum: int, maximum: int) -> int:
	assert(minimum <= maximum, "minimum must not exceed maximum")
	return _generator.randi_range(minimum, maximum)
