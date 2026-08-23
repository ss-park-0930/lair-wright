extends SceneTree

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("run_tests")


func run_tests() -> void:
	_test_wave_covers_every_route()
	_test_low_intelligence_is_nearly_uniform()
	_test_high_intelligence_prefers_short_routes_without_eliminating_long_routes()

	if _failures.is_empty():
		print("ENEMY_ROUTE_ASSIGNMENT_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_wave_covers_every_route() -> void:
	var routes := _create_routes()
	var intelligence := PackedFloat32Array([0.2, 0.5, 0.9])
	var assignments := EnemyRouteAssignmentPolicy.new().assign_routes(
		routes,
		intelligence,
		SeededRandomSource.new(41)
	)
	var used_ids: Array[StringName] = []
	for route in assignments:
		if route.get_id() not in used_ids:
			used_ids.append(route.get_id())
	_expect(used_ids.size() == routes.size(), "wave did not assign at least one enemy to every valid route")


func _test_low_intelligence_is_nearly_uniform() -> void:
	var assignments := _assign_many(0.0, 3000, 101)
	var counts := _count_assignments(assignments)
	var minimum := mini(counts[0], mini(counts[1], counts[2]))
	var maximum := maxi(counts[0], maxi(counts[1], counts[2]))
	_expect(maximum - minimum < 180, "low-intelligence route selection is not approximately uniform: %s" % [counts])


func _test_high_intelligence_prefers_short_routes_without_eliminating_long_routes() -> void:
	var assignments := _assign_many(1.0, 3000, 202)
	var counts := _count_assignments(assignments)
	_expect(counts[0] > counts[1], "high intelligence did not prefer the shortest route: %s" % [counts])
	_expect(counts[1] > counts[2], "high intelligence did not rank routes by travel cost: %s" % [counts])
	_expect(counts[2] > 0, "highest intelligence made the longest route impossible")


func _assign_many(intelligence_value: float, enemy_count: int, random_seed: int) -> Array[DungeonRouteSnapshot]:
	var intelligence := PackedFloat32Array()
	intelligence.resize(enemy_count)
	intelligence.fill(intelligence_value)
	return EnemyRouteAssignmentPolicy.new().assign_routes(
		_create_routes(),
		intelligence,
		SeededRandomSource.new(random_seed)
	)


func _create_routes() -> Array[DungeonRouteSnapshot]:
	return [
		DungeonRouteSnapshot.new(&"short", PackedInt32Array([0, 1]), 10.0),
		DungeonRouteSnapshot.new(&"middle", PackedInt32Array([0, 2, 1]), 14.0),
		DungeonRouteSnapshot.new(&"long", PackedInt32Array([0, 3, 4, 1]), 20.0),
	]


func _count_assignments(assignments: Array[DungeonRouteSnapshot]) -> PackedInt32Array:
	var counts := PackedInt32Array([0, 0, 0])
	for route in assignments:
		match route.get_id():
			&"short":
				counts[0] += 1
			&"middle":
				counts[1] += 1
			&"long":
				counts[2] += 1
	return counts


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
