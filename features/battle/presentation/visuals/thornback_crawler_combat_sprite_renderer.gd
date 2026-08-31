class_name ThornbackCrawlerCombatSpriteRenderer
extends RefCounted

const SPRITE_SHEET: Texture2D = preload(
	"res://assets/battle/enemies/thornback_crawler/thornback_crawler_sheet.png"
)
const FRAME_SIZE := Vector2(384.0, 512.0)
const DRAW_SIZE := Vector2(104.0, 138.6667)
const FRAME_DRAW_SCALE := DRAW_SIZE / FRAME_SIZE
const SOURCE_GUTTER_START := Vector2(16.0, 2.0)
const SOURCE_GUTTER_END := Vector2(32.0, 2.0)
const WALK_FOOT_BASELINE_Y := 404.0
const ATTACK_FOOT_BASELINE_Y := 344.0
const FRAME_COUNT := 4
const WALK_FPS := 7.0
const WINDUP_END := 0.30
const STRIKE_END := 0.56
const ATTACK_WINDUP_DISTANCE := 15.0
const ATTACK_STRIKE_DISTANCE := 50.0


## Draws a readable windup, forward strike, and recovery from unit action progress.
func draw(
	canvas: CanvasItem,
	position: Vector2,
	unit_id: int,
	action_kind: UnitActionKind.Type,
	action_progress: float,
	elapsed_time: float,
	facing_direction: Vector2,
	visual_scale: float
) -> void:
	var attacking := action_kind == UnitActionKind.Type.ATTACKING
	var progress := clampf(action_progress, 0.0, 1.0)
	var row := 1 if attacking else 0
	var frame := _attack_frame(progress) \
		if attacking else _walk_frame(unit_id, elapsed_time)
	var source_rect := Rect2(
		Vector2(float(frame) * FRAME_SIZE.x, float(row) * FRAME_SIZE.y)
			+ SOURCE_GUTTER_START,
		FRAME_SIZE - SOURCE_GUTTER_START - SOURCE_GUTTER_END
	)
	var frame_offset := SOURCE_GUTTER_START * FRAME_DRAW_SCALE
	if attacking:
		frame_offset.y += (
			WALK_FOOT_BASELINE_Y - ATTACK_FOOT_BASELINE_Y
		) * FRAME_DRAW_SCALE.y
	var destination_rect := Rect2(
		-DRAW_SIZE * 0.5 + frame_offset,
		source_rect.size * FRAME_DRAW_SCALE
	)
	var direction := facing_direction.normalized()
	if direction.length_squared() <= 0.000001:
		direction = Vector2.RIGHT
	var draw_position := position
	var rotation := 0.0
	var action_scale := Vector2.ONE
	if attacking:
		draw_position += direction * _attack_offset(progress) * visual_scale
		rotation = _attack_rotation(progress, direction)
		action_scale = _attack_scale(progress)
	var horizontal_scale := -visual_scale \
		if direction.x < -0.001 else visual_scale
	canvas.draw_set_transform(
		draw_position,
		rotation,
		Vector2(
			horizontal_scale * action_scale.x,
			visual_scale * action_scale.y
		)
	)
	canvas.draw_texture_rect_region(
		SPRITE_SHEET,
		destination_rect,
		source_rect,
		Color.WHITE,
		false,
		true
	)
	canvas.draw_set_transform(Vector2.ZERO)
	if attacking:
		_draw_strike_trail(canvas, draw_position, direction, progress, visual_scale)


func _walk_frame(unit_id: int, elapsed_time: float) -> int:
	var phase_offset := float(posmod(unit_id, FRAME_COUNT)) / WALK_FPS
	return int(floor((elapsed_time + phase_offset) * WALK_FPS)) % FRAME_COUNT


func _attack_frame(progress: float) -> int:
	if progress < 0.22:
		return 0
	if progress < 0.40:
		return 1
	if progress < 0.68:
		return 2
	return 3


func _attack_offset(progress: float) -> float:
	if progress < WINDUP_END:
		return -ATTACK_WINDUP_DISTANCE \
			* _smoothstep(progress / WINDUP_END)
	if progress < STRIKE_END:
		var strike_progress := _smoothstep(
			(progress - WINDUP_END) / (STRIKE_END - WINDUP_END)
		)
		return lerpf(
			-ATTACK_WINDUP_DISTANCE,
			ATTACK_STRIKE_DISTANCE,
			strike_progress
		)
	var recovery_progress := _smoothstep(
		(progress - STRIKE_END) / (1.0 - STRIKE_END)
	)
	return lerpf(ATTACK_STRIKE_DISTANCE, 0.0, recovery_progress)


func _attack_rotation(progress: float, direction: Vector2) -> float:
	var side := -1.0 if direction.x < 0.0 else 1.0
	if progress < WINDUP_END:
		return -0.10 * side * _smoothstep(progress / WINDUP_END)
	if progress < STRIKE_END:
		return lerpf(
			-0.10 * side,
			0.08 * side,
			_smoothstep((progress - WINDUP_END) / (STRIKE_END - WINDUP_END))
		)
	return 0.08 * side * (1.0 - _smoothstep(
		(progress - STRIKE_END) / (1.0 - STRIKE_END)
	))


func _attack_scale(progress: float) -> Vector2:
	if progress < WINDUP_END:
		var windup := _smoothstep(progress / WINDUP_END)
		return Vector2(1.0 - 0.10 * windup, 1.0 + 0.08 * windup)
	if progress < STRIKE_END:
		var strike := sin(
			clampf((progress - WINDUP_END) / (STRIKE_END - WINDUP_END), 0.0, 1.0)
			* PI
		)
		return Vector2(1.0 + 0.12 * strike, 1.0 - 0.08 * strike)
	return Vector2.ONE


func _draw_strike_trail(
	canvas: CanvasItem,
	draw_position: Vector2,
	direction: Vector2,
	progress: float,
	visual_scale: float
) -> void:
	if progress < 0.40 or progress > 0.66:
		return
	var trail_progress := (progress - 0.40) / 0.26
	var strength := sin(trail_progress * PI)
	var center := draw_position + direction * 42.0 * visual_scale
	var angle := direction.angle()
	canvas.draw_arc(
		center,
		34.0 * visual_scale,
		angle - 0.78,
		angle + 0.78,
		18,
		Color(1.0, 0.18, 0.08, 0.82 * strength),
		maxf(2.0, 4.0 * visual_scale * strength),
		true
	)


func _smoothstep(value: float) -> float:
	var clamped := clampf(value, 0.0, 1.0)
	return clamped * clamped * (3.0 - 2.0 * clamped)
