extends SceneTree

var _failures: Array[String] = []
var _damage_time := -1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var simulation := GuardEncounterSimulation.new()
	simulation.unit_damaged.connect(_on_unit_damaged.bind(simulation))
	simulation.setup(Vector2(0.0, 70.0), Vector2(310.0, 36.0))
	var attack_started_at := -1.0
	var attack_frames := 0
	for _step in range(300):
		simulation.advance(1.0 / 60.0)
		if simulation.get_spider_unit().get_action().get_kind() \
				== UnitActionKind.Type.ATTACKING:
			attack_frames += 1
			if attack_started_at < 0.0:
				attack_started_at = simulation.get_elapsed_time()
		if _damage_time >= 0.0:
			break
	_expect(attack_started_at > 0.0, "spider attack state never started")
	_expect(attack_started_at < 2.0, "first spider attack started too late")
	_expect(attack_frames >= 20, "spider attack was too short to read visually")
	_expect(_damage_time > attack_started_at, "damage occurred before attack started")
	_expect(_damage_time < 3.0, "first spider impact occurred too late")
	if _failures.is_empty():
		print(
			"GUARD_ATTACK_TIMING_OK start=%.3f impact=%.3f frames=%d"
			% [attack_started_at, _damage_time, attack_frames]
		)
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _on_unit_damaged(
	_event: UnitDamagedEvent,
	simulation: GuardEncounterSimulation
) -> void:
	_damage_time = simulation.get_elapsed_time()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
