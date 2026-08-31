class_name ThornbackCrawlerBattleSpriteRenderer
extends RefCounted

const SPRITE_SHEET: Texture2D = preload(
	"res://assets/battle/enemies/thornback_crawler/thornback_crawler_sheet_v2.png"
)
const FRAME_SIZE := Vector2(512.0, 512.0)
const FRAME_COUNT := 4
const ROW_IDLE := 0
const ROW_MOVE := 1
const ROW_ATTACK := 2
const ROW_DEFEATED := 3
const LOGICAL_ANCHOR := Vector2(256.0, 416.0)
const PIXEL_DRAW_SCALE := 0.27083334
const SOURCE_GUTTER := Vector2(2.0, 2.0)
const IDLE_FPS := 3.5
const MOVE_FPS := 7.0
const WINDUP_END := 0.30
const STRIKE_END := 0.56
const ATTACK_WINDUP_DISTANCE := 15.0
const ATTACK_STRIKE_DISTANCE := 50.0
const DEFEATED_ANIMATION_DURATION := 0.60


## Draws idle, move, attack, or defeated frames from the standardized 4x4 sheet.
func draw(
	canvas: CanvasItem,
	position: Vector2,
	unit_id: int,
	action_kind: UnitActionKind.Type,
	action_progress: float,
	defeat_progress: float,
	elapsed_time: float,
	facing_direction: Vector2,
	visual_scale: float
) -> void:
	var progress := clampf(action_progress, 0.0, 1.0)
	var row := _row_for_action(action_kind)
	var frame := _frame_for_action(
		action_kind,
		unit_id,
		progress,
		clampf(defeat_progress, 0.0, 1.0),
		elapsed_time
	)
	var source_rect := Rect2(
		Vector2(float(frame) * FRAME_SIZE.x, float(row) * FRAME_SIZE.y)
			+ SOURCE_GUTTER,
		FRAME_SIZE - SOURCE_GUTTER * 2.0
	)
	var destination_rect := Rect2(
		(-LOGICAL_ANCHOR + SOURCE_GUTTER) * PIXEL_DRAW_SCALE,
		source_rect.size * PIXEL_DRAW_SCALE
	)
	var direction := facing_direction.normalized()
	if direction.length_squared() <= 0.000001:
		direction = Vector2.RIGHT
	var draw_position := position
	var rotation := 0.0
	var action_scale := Vector2.ONE
	if action_kind == UnitActionKind.Type.ATTACKING:
		draw_position += direction * _attack_offset(progress) * visual_scale
		rotation = _attack_rotation(progress, direction)
		action_scale = _attack_scale(progress)
	var horizontal_scale := -visual_scale \
		if direction.x < -0.001 else visual_scale
	if action_kind == UnitActionKind.Type.ATTACKING:
		_draw_claw_motion_blur(
			canvas,
			draw_position,
			direction,
			progress,
			visual_scale
		)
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


func _row_for_action(action_kind: UnitActionKind.Type) -> int:
	match action_kind:
		UnitActionKind.Type.MOVING:
			return ROW_MOVE
		UnitActionKind.Type.ATTACKING:
			return ROW_ATTACK
		UnitActionKind.Type.DEFEATED:
			return ROW_DEFEATED
		_:
			return ROW_IDLE


func _frame_for_action(
	action_kind: UnitActionKind.Type,
	unit_id: int,
	action_progress: float,
	defeat_progress: float,
	elapsed_time: float
) -> int:
	match action_kind:
		UnitActionKind.Type.ATTACKING:
			return _attack_frame(action_progress)
		UnitActionKind.Type.DEFEATED:
			return _defeated_frame(defeat_progress)
		UnitActionKind.Type.MOVING:
			return _loop_frame(unit_id, elapsed_time, MOVE_FPS)
		_:
			return _loop_frame(unit_id, elapsed_time, IDLE_FPS)


func _loop_frame(unit_id: int, elapsed_time: float, frames_per_second: float) -> int:
	var phase_offset := float(posmod(unit_id, FRAME_COUNT)) / frames_per_second
	return int(floor((elapsed_time + phase_offset) * frames_per_second)) % FRAME_COUNT


func _attack_frame(progress: float) -> int:
	if progress < 0.22:
		return 0
	if progress < 0.40:
		return 1
	if progress < 0.68:
		return 2
	return 3


func _defeated_frame(progress: float) -> int:
	if progress < 0.20:
		return 0
	if progress < 0.45:
		return 1
	if progress < 0.72:
		return 2
	return 3


func _attack_offset(progress: float) -> float:
	if progress < WINDUP_END:
		return -ATTACK_WINDUP_DISTANCE * _smoothstep(progress / WINDUP_END)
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
			clampf(
				(progress - WINDUP_END) / (STRIKE_END - WINDUP_END),
				0.0,
				1.0
			) * PI
		)
		return Vector2(1.0 + 0.12 * strike, 1.0 - 0.08 * strike)
	return Vector2.ONE


func _draw_claw_motion_blur(
	canvas: CanvasItem,
	draw_position: Vector2,
	direction: Vector2,
	progress: float,
	visual_scale: float
) -> void:
	const TRAIL_START := 0.37
	const TRAIL_END := 0.61
	const SEGMENT_COUNT := 7
	if progress < TRAIL_START or progress > TRAIL_END:
		return
	var phase := (progress - TRAIL_START) / (TRAIL_END - TRAIL_START)
	var strength: float = pow(sin(phase * PI), 1.6)
	var normal := Vector2(-direction.y, direction.x)
	var claw_origin := (
		draw_position
		- Vector2(0.0, 20.0 * visual_scale)
		+ direction * 27.0 * visual_scale
	)
	for claw_index in range(2):
		var side := -1.0 if claw_index == 0 else 1.0
		var lane_offset := normal * side * 11.0 * visual_scale
		var previous_point := (
			claw_origin
			- direction * 34.0 * visual_scale
			+ lane_offset
		)
		for segment in range(1, SEGMENT_COUNT + 1):
			var segment_progress := float(segment) / float(SEGMENT_COUNT)
			var taper := sin(segment_progress * PI)
			var current_point := (
				claw_origin
				+ direction * lerpf(
					-34.0,
					18.0,
					segment_progress
				) * visual_scale
				+ lane_offset
				+ normal * side * sin(segment_progress * PI)
					* 6.0 * visual_scale
			)
			canvas.draw_line(
				previous_point,
				current_point,
				Color(
					0.74,
					0.055,
					0.025,
					0.24 * strength * taper
				),
				maxf(
					0.8,
					(1.0 + 1.5 * taper) * visual_scale
				),
				true
			)
			if segment_progress >= 0.42:
				canvas.draw_line(
					previous_point,
					current_point,
					Color(
						1.0,
						0.31,
						0.11,
						0.11 * strength * taper
					),
					maxf(
						0.6,
						(0.55 + 0.55 * taper) * visual_scale
					),
					true
				)
			previous_point = current_point


func _smoothstep(value: float) -> float:
	var clamped := clampf(value, 0.0, 1.0)
	return clamped * clamped * (3.0 - 2.0 * clamped)


