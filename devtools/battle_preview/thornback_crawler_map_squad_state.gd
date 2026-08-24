class_name ThornbackCrawlerMapSquadState
extends RefCounted

enum MotionState {
	WAITING,
	MOVING,
	ATTACKING,
	RESETTING,
}

const DISTANCE_EPSILON := 0.0001

var squad_id: int
var member_count: int
var route_points: Array[Vector2] = []
var motion_state := MotionState.WAITING
var wait_remaining := 0.0
var attack_elapsed := 0.0
var head_distance := 0.0

var _cumulative_distances := PackedFloat32Array()
var _stop_distances := PackedFloat32Array()
var _next_stop_cursor := 0


func _init(
	id: int,
	size: int,
	points: Array[Vector2],
	stop_waypoint_indices: PackedInt32Array,
	spawn_delay: float
) -> void:
	assert(id > 0, "squad id must be positive")
	assert(size >= 2 and size <= 5, "map-test squad size must be between 2 and 5")
	assert(points.size() >= 2, "map-test squad requires a route")
	squad_id = id
	member_count = size
	route_points = points.duplicate()
	wait_remaining = maxf(0.0, spawn_delay)
	_build_distances(stop_waypoint_indices)


func advance(
	delta: float,
	move_speed: float,
	attack_duration: float,
	loop_delay: float
) -> int:
	match motion_state:
		MotionState.WAITING, MotionState.RESETTING:
			wait_remaining -= delta
			if wait_remaining <= 0.0:
				motion_state = MotionState.MOVING
		MotionState.MOVING:
			_advance_movement(delta, move_speed)
		MotionState.ATTACKING:
			attack_elapsed += delta
			if attack_elapsed >= attack_duration:
				_finish_attack(loop_delay)
				return 1
	return 0


func is_visible() -> bool:
	return motion_state in [MotionState.MOVING, MotionState.ATTACKING]


func is_attacking() -> bool:
	return motion_state == MotionState.ATTACKING


func get_total_distance() -> float:
	return 0.0 if _cumulative_distances.is_empty() else _cumulative_distances[-1]


func sample_position(distance: float) -> Vector2:
	var segment_index := _find_segment_index(distance)
	var segment_start := _cumulative_distances[segment_index]
	var segment_end := _cumulative_distances[segment_index + 1]
	var segment_length := maxf(DISTANCE_EPSILON, segment_end - segment_start)
	var amount := clampf((distance - segment_start) / segment_length, 0.0, 1.0)
	return route_points[segment_index].lerp(route_points[segment_index + 1], amount)


func sample_direction(distance: float) -> Vector2:
	var segment_index := _find_segment_index(distance)
	return (route_points[segment_index + 1] - route_points[segment_index]).normalized()


func _build_distances(stop_waypoint_indices: PackedInt32Array) -> void:
	_cumulative_distances = PackedFloat32Array([0.0])
	for index in range(1, route_points.size()):
		_cumulative_distances.append(
			_cumulative_distances[-1] + route_points[index - 1].distance_to(route_points[index])
		)
	for waypoint_index in stop_waypoint_indices:
		if waypoint_index > 0 and waypoint_index < _cumulative_distances.size():
			_stop_distances.append(_cumulative_distances[waypoint_index])


func _advance_movement(delta: float, move_speed: float) -> void:
	var target_distance := get_total_distance()
	if _next_stop_cursor < _stop_distances.size():
		target_distance = _stop_distances[_next_stop_cursor]
	head_distance = minf(target_distance, head_distance + move_speed * delta)
	if head_distance >= target_distance - DISTANCE_EPSILON:
		motion_state = MotionState.ATTACKING
		attack_elapsed = 0.0


func _finish_attack(loop_delay: float) -> void:
	attack_elapsed = 0.0
	_next_stop_cursor += 1
	if head_distance >= get_total_distance() - DISTANCE_EPSILON:
		head_distance = 0.0
		_next_stop_cursor = 0
		wait_remaining = maxf(0.0, loop_delay + float(squad_id % 3) * 0.12)
		motion_state = MotionState.RESETTING
		return
	motion_state = MotionState.MOVING


func _find_segment_index(distance: float) -> int:
	var clamped_distance := clampf(distance, 0.0, get_total_distance())
	for index in range(_cumulative_distances.size() - 1):
		if clamped_distance <= _cumulative_distances[index + 1] + DISTANCE_EPSILON:
			return index
	return maxi(0, route_points.size() - 2)
