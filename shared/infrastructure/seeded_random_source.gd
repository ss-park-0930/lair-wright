class_name SeededRandomSource
extends RandomSource

var _generator: RandomNumberGenerator


func _init(random_seed: int) -> void:
	_generator = RandomNumberGenerator.new()
	_generator.seed = random_seed


func next_float() -> float:
	return _generator.randf()


func next_int(minimum: int, maximum: int) -> int:
	assert(minimum <= maximum, "minimum must not exceed maximum")
	return _generator.randi_range(minimum, maximum)
