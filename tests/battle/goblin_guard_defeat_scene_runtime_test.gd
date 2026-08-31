extends SceneTree

const TEST_FRAME_COUNT := 660
const TEST_DELTA := 1.0 / 60.0

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene: PackedScene = load(
		"res://scenes/goblin_guard_defeat_encounter_demo.tscn"
	)
	var demo := packed_scene.instantiate() as GoblinGuardDefeatEncounterDemo
	root.add_child(demo)
	demo.set_process(false)
	var damage_count: Array[int] = [0]
	var attack_frame_count := 0
	demo._simulation.unit_damaged.connect(
		func(_event: UnitDamagedEvent) -> void:
			damage_count[0] += 1
	)
	for _frame in range(TEST_FRAME_COUNT):
		demo._process(TEST_DELTA)
		if demo._simulation.get_spider_unit().get_action().get_kind() \
				== UnitActionKind.Type.ATTACKING:
			attack_frame_count += 1
	var goblin := demo._simulation.get_goblin_unit()
	_expect(attack_frame_count >= 150, "scene did not display repeated attacks")
	_expect(damage_count[0] == 8, "scene did not apply eight spider impacts")
	_expect(
		is_zero_approx(goblin.get_health().get_current_health()),
		"scene goblin HP did not reach zero"
	)
	_expect(
		goblin.get_action().get_kind() == UnitActionKind.Type.DEFEATED,
		"scene goblin did not enter the defeated action"
	)
	print(
		"GOBLIN_DEFEAT_SCENE_RESULT attacks=%d impacts=%d hp=%.1f"
		% [attack_frame_count, damage_count[0], goblin.get_health().get_current_health()]
	)
	if _failures.is_empty():
		print("GOBLIN_DEFEAT_SCENE_RUNTIME_OK")
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
