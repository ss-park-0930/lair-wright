extends SceneTree

var _damage_count: Array[int] = [0]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene: PackedScene = load(
		"res://scenes/goblin_guard_defeat_encounter_demo.tscn"
	)
	var demo := packed_scene.instantiate() as GoblinGuardDefeatEncounterDemo
	demo._simulation.unit_damaged.connect(
		func(_event: UnitDamagedEvent) -> void:
			_damage_count[0] += 1
	)
	root.add_child(demo)
	await create_timer(3.2).timeout
	var spider_action := demo._simulation.get_spider_unit().get_action()
	var goblin_health := demo._simulation.get_goblin_unit().get_health()
	print(
		"GOBLIN_DEFEAT_AUTOPROCESS_RESULT impacts=%d hp=%.1f action=%d"
		% [
			_damage_count[0],
			goblin_health.get_current_health(),
			spider_action.get_kind(),
		]
	)
	if _damage_count[0] < 2:
		push_error("live scene processing did not produce repeated spider attacks")
		quit(1)
		return
	print("GOBLIN_DEFEAT_SCENE_AUTOPROCESS_OK")
	quit()
