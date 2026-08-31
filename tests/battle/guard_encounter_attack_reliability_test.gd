extends SceneTree

const EXPECTED_ATTACK_COUNT := 3
const TEST_DURATION := 6.0

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_run_case(&"30_fps", [1.0 / 30.0])
	_run_case(&"60_fps", [1.0 / 60.0])
	_run_case(&"120_fps", [1.0 / 120.0])
	_run_case(&"stutter", [0.008, 0.016, 0.045, 0.012, 0.027])
	if _failures.is_empty():
		print("GUARD_ATTACK_RELIABILITY_OK")
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _run_case(case_name: StringName, deltas: Array[float]) -> void:
	var simulation := GuardEncounterSimulation.new()
	var damage_count: Array[int] = [0]
	simulation.unit_damaged.connect(
		func(_event: UnitDamagedEvent) -> void:
			damage_count[0] += 1
	)
	simulation.setup(Vector2(0.0, 70.0), Vector2(310.0, 36.0))
	var elapsed := 0.0
	var delta_index := 0
	while elapsed < TEST_DURATION:
		var delta := deltas[delta_index % deltas.size()]
		simulation.advance(delta)
		elapsed += delta
		delta_index += 1
	_expect(
		damage_count[0] >= EXPECTED_ATTACK_COUNT,
		"%s produced only %d attacks in %.1f seconds"
			% [case_name, damage_count[0], TEST_DURATION]
	)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
