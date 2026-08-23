class_name EnemyRouteAssignmentPolicy
extends RefCounted

const MAX_SHORTEST_ROUTE_BIAS_EXPONENT := 4.0


## Assigns one stable route per enemy. When possible, every route is used at least once.
func assign_routes(
	valid_routes: Array[DungeonRouteSnapshot],
	enemy_intelligences: PackedFloat32Array,
	random_source: RandomSource
) -> Array[DungeonRouteSnapshot]:
	assert(not valid_routes.is_empty(), "at least one valid route is required")
	assert(not enemy_intelligences.is_empty(), "at least one enemy is required")
	assert(random_source != null, "random source is required")
	var assignments: Array[DungeonRouteSnapshot] = []
	assignments.resize(enemy_intelligences.size())

	var covered_routes := valid_routes.duplicate()
	_shuffle(covered_routes, random_source)
	var coverage_count := mini(enemy_intelligences.size(), covered_routes.size())
	for index in range(coverage_count):
		assignments[index] = covered_routes[index]
	for index in range(coverage_count, enemy_intelligences.size()):
		assignments[index] = choose_route(
			valid_routes,
			enemy_intelligences[index],
			random_source
		)
	return assignments


## Intelligence is normalized to 0..1. Even at 1, every valid route keeps non-zero weight.
func choose_route(
	valid_routes: Array[DungeonRouteSnapshot],
	intelligence: float,
	random_source: RandomSource
) -> DungeonRouteSnapshot:
	assert(not valid_routes.is_empty(), "at least one valid route is required")
	assert(random_source != null, "random source is required")
	var normalized_intelligence := clampf(intelligence, 0.0, 1.0)
	var shortest_cost := valid_routes[0].get_travel_cost()
	for route in valid_routes:
		shortest_cost = minf(shortest_cost, route.get_travel_cost())

	var exponent := normalized_intelligence * MAX_SHORTEST_ROUTE_BIAS_EXPONENT
	var total_weight := 0.0
	var weights := PackedFloat32Array()
	for route in valid_routes:
		var weight := pow(shortest_cost / route.get_travel_cost(), exponent)
		weights.append(weight)
		total_weight += weight

	var roll := random_source.next_float() * total_weight
	var accumulated := 0.0
	for index in range(valid_routes.size()):
		accumulated += weights[index]
		if roll <= accumulated:
			return valid_routes[index]
	return valid_routes[valid_routes.size() - 1]


func _shuffle(routes: Array[DungeonRouteSnapshot], random_source: RandomSource) -> void:
	for index in range(routes.size() - 1, 0, -1):
		var swap_index := random_source.next_int(0, index)
		var temporary := routes[index]
		routes[index] = routes[swap_index]
		routes[swap_index] = temporary
