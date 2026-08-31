extends SceneTree

var _failures: Array[String] = []
var _damage_events: Array[UnitDamagedEvent] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var simulation := GuardEncounterSimulation.new()
	simulation.unit_damaged.connect(_on_unit_damaged)
	simulation.setup(Vector2(100.0, 200.0), Vector2(600.0, 200.0))
	var initial_spider_x := simulation.get_spider_unit() \
		.get_location().get_map_position().x
	for _step in range(120):
		simulation.advance(0.05)
		if not _damage_events.is_empty():
			break
	var spider := simulation.get_spider_unit()
	var goblin := simulation.get_goblin_unit()
	_expect(
		spider.get_faction() == UnitFaction.Type.INVADER,
		"spider faction changed"
	)
	_expect(
		goblin.get_faction() == UnitFaction.Type.DEFENDER,
		"goblin faction changed"
	)
	_expect(
		spider.get_location().get_map_position().x > initial_spider_x,
		"spider did not move toward the goblin"
	)
	_expect(
		_damage_events.size() == 1,
		"attack impact did not emit one damage event"
	)
	if not _damage_events.is_empty():
		var event := _damage_events[0]
		_expect(
			event.get_source_unit_id() == GuardEncounterSimulation.SPIDER_UNIT_ID,
			"damage source was not the spider"
		)
		_expect(
			event.get_target_unit_id() == GuardEncounterSimulation.GOBLIN_UNIT_ID,
			"damage target was not the goblin"
		)
		_expect(
			event.get_applied_damage() > 0.0,
			"damage event had no applied damage"
		)
	_expect(
		goblin.get_health().get_shield()
			< GuardEncounterSimulation.GOBLIN_INITIAL_SHIELD,
		"goblin shield did not absorb the impact"
	)
	_expect(
		goblin.get_health().get_current_health()
			== GuardEncounterSimulation.GOBLIN_MAXIMUM_HEALTH,
		"first guarded impact bypassed the remaining shield"
	)
	_finish()


func _on_unit_damaged(event: UnitDamagedEvent) -> void:
	_damage_events.append(event)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("GUARD_ENCOUNTER_SIMULATION_OK")
		quit()
		return
	for failure in _failures:
		push_error(failure)
	quit(1)
