class_name ThornbackCrawlerDemo
extends Node2D

enum MotionState { MOVING, WINDUP, STRIKE, RECOVERY, HIT }

const MOVE_SPEED := 190.0
const ARRIVAL_DISTANCE := 16.0
const WINDUP_DURATION := 0.28
const STRIKE_DURATION := 0.18
const RECOVERY_DURATION := 0.34
const HIT_DURATION := ThornbackCrawlerSpriteRenderer.HIT_EFFECT_DURATION
const MONSTER_SCALE := 1.55
const ARENA_MARGIN := Vector2(180.0, 170.0)

var _renderer := ThornbackCrawlerSpriteRenderer.new()
var _monster_position := Vector2.ZERO
var _movement_direction := Vector2.RIGHT
var _targets: Array[Vector2] = []
var _target_index := 0
var _state := MotionState.MOVING
var _state_time := 0.0
var _elapsed_time := 0.0
var _target_hit_flash := 0.0


func _ready() -> void:
	_rebuild_arena()
	get_viewport().size_changed.connect(_rebuild_arena)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed_time += delta
	_target_hit_flash = maxf(0.0, _target_hit_flash - delta)
	match _state:
		MotionState.MOVING:
			_update_movement(delta)
		MotionState.WINDUP:
			_advance_state(delta, WINDUP_DURATION, MotionState.STRIKE)
		MotionState.STRIKE:
			if _advance_state(delta, STRIKE_DURATION, MotionState.RECOVERY):
				_target_hit_flash = 0.16
		MotionState.RECOVERY:
			_advance_state(delta, RECOVERY_DURATION, MotionState.HIT)
		MotionState.HIT:
			if _advance_state(delta, HIT_DURATION, MotionState.MOVING):
				_target_index = (_target_index + 1) % _targets.size()
	queue_redraw()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#08120f"), true)
	draw_circle(viewport_size * 0.5, minf(viewport_size.x, viewport_size.y) * 0.42, Color("#10201a"))
	draw_arc(
		viewport_size * 0.5,
		minf(viewport_size.x, viewport_size.y) * 0.42,
		0.0,
		TAU,
		96,
		Color("#213a31"),
		4.0
	)
	draw_line(_targets[0], _targets[1], Color(0.31, 0.20, 0.18, 0.38), 28.0, true)
	draw_line(_targets[0], _targets[1], Color(0.63, 0.33, 0.25, 0.24), 5.0, true)

	for index in _targets.size():
		var target_color := Color("#ff755e") if index == _target_index and _target_hit_flash > 0.0 else Color("#5f7467")
		draw_circle(_targets[index], 31.0, Color("#0a0e0c"))
		draw_circle(_targets[index], 24.0, target_color)
		draw_line(_targets[index] + Vector2(-14.0, -14.0), _targets[index] + Vector2(14.0, 14.0), Color("#18211c"), 6.0, true)
		draw_line(_targets[index] + Vector2(14.0, -14.0), _targets[index] + Vector2(-14.0, 14.0), Color("#18211c"), 6.0, true)

	_renderer.draw(
		self,
		_monster_position,
		1,
		_is_attacking(),
		_attack_cooldown_for_frame(),
		_elapsed_time,
		_movement_direction,
		MONSTER_SCALE,
		_hit_progress(),
		-_movement_direction
	)


func _rebuild_arena() -> void:
	var viewport_size := get_viewport_rect().size
	_targets = [
		Vector2(ARENA_MARGIN.x, viewport_size.y * 0.5),
		Vector2(viewport_size.x - ARENA_MARGIN.x, viewport_size.y * 0.5),
	]
	if _monster_position == Vector2.ZERO:
		_monster_position = viewport_size * 0.5
	queue_redraw()


func _update_movement(delta: float) -> void:
	var offset := _targets[_target_index] - _monster_position
	if offset.length() <= ARRIVAL_DISTANCE:
		_state = MotionState.WINDUP
		_state_time = 0.0
		return
	_movement_direction = offset.normalized()
	_monster_position += _movement_direction * minf(MOVE_SPEED * delta, offset.length())


func _advance_state(delta: float, duration: float, next_state: MotionState) -> bool:
	_state_time += delta
	if _state_time < duration:
		return false
	_state = next_state
	_state_time = 0.0
	return true


func _attack_cooldown_for_frame() -> float:
	match _state:
		MotionState.WINDUP:
			return 0.30
		MotionState.STRIKE:
			return 0.08
		MotionState.RECOVERY:
			return 1.20
		_:
			return 0.60


func _is_attacking() -> bool:
	return _state == MotionState.WINDUP \
		or _state == MotionState.STRIKE \
		or _state == MotionState.RECOVERY


func _hit_progress() -> float:
	if _state != MotionState.HIT:
		return 0.0
	return 1.0 - clampf(_state_time / HIT_DURATION, 0.0, 1.0)
