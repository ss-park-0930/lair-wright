class_name GoblinGuardActionSpriteRenderer
extends RefCounted

const SPRITE_SHEET: Texture2D = preload(
	"res://assets/battle/units/goblin_guard/goblin_guard_full_sheet.png"
)
const FRAME_SIZE := Vector2(384.0, 1024.0 / 3.0)
const SOURCE_GUTTER := Vector2(8.0, 2.0)
const FRAME_DRAW_SCALE := 0.55
const IDLE_ROW := 0
const MOVE_ROW := 1
const ATTACK_ROW := 2
const FRAME_COUNT := 4
const IDLE_FPS := 3.5
const HIT_EFFECT_DURATION := 0.18
const HIT_RECOIL_DISTANCE := 5.0


## Draws action-speed-controlled frames. Damage feedback remains an overlay effect.
func draw(
	canvas: CanvasItem,
	position: Vector2,
	unit_id: int,
	action_kind: UnitActionKind.Type,
	action_progress: float,
	movement_cycle: float,
	elapsed_time: float,
	facing_direction: Vector2,
	visual_scale: float,
	hit_progress: float = 0.0
) -> void:
	var row := _row_for_action(action_kind)
	var frame := _frame_for_action(
		action_kind,
		action_progress,
		movement_cycle,
		unit_id,
		elapsed_time
	)
	var source_rect := Rect2(
		Vector2(float(frame) * FRAME_SIZE.x, float(row) * FRAME_SIZE.y)
			+ SOURCE_GUTTER,
		FRAME_SIZE - SOURCE_GUTTER * 2.0
	)
	var destination_rect := Rect2(
		Vector2(
			-source_rect.size.x * FRAME_DRAW_SCALE * 0.5,
			-(_foot_baseline(row) - SOURCE_GUTTER.y) * FRAME_DRAW_SCALE
		),
		source_rect.size * FRAME_DRAW_SCALE
	)
	var hit_strength := clampf(hit_progress, 0.0, 1.0)
	var recoil_direction := -facing_direction.normalized()
	if recoil_direction.length_squared() <= 0.000001:
		recoil_direction = Vector2.LEFT
	var draw_position := position \
		+ recoil_direction * HIT_RECOIL_DISTANCE * _hit_ease(hit_strength) \
			* visual_scale
	var horizontal_scale := -visual_scale \
		if facing_direction.x < -0.001 else visual_scale
	var hit_squash := 0.045 * hit_strength
	canvas.draw_set_transform(
		draw_position,
		0.0,
		Vector2(
			horizontal_scale * (1.0 + hit_squash),
			visual_scale * (1.0 - hit_squash)
		)
	)
	canvas.draw_texture_rect_region(
		SPRITE_SHEET,
		destination_rect,
		source_rect,
		_hit_modulate(hit_strength),
		false,
		true
	)
	canvas.draw_set_transform(Vector2.ZERO)
	if hit_strength > 0.0:
		_draw_hit_burst(
			canvas,
			draw_position,
			unit_id,
			-recoil_direction,
			hit_strength,
			visual_scale
		)


func _row_for_action(action_kind: UnitActionKind.Type) -> int:
	match action_kind:
		UnitActionKind.Type.MOVING:
			return MOVE_ROW
		UnitActionKind.Type.ATTACKING:
			return ATTACK_ROW
		_:
			return IDLE_ROW


func _frame_for_action(
	action_kind: UnitActionKind.Type,
	action_progress: float,
	movement_cycle: float,
	unit_id: int,
	elapsed_time: float
) -> int:
	match action_kind:
		UnitActionKind.Type.MOVING:
			return posmod(
				int(floor(movement_cycle * FRAME_COUNT)),
				FRAME_COUNT
			)
		UnitActionKind.Type.ATTACKING:
			return clampi(
				int(floor(clampf(action_progress, 0.0, 1.0) * FRAME_COUNT)),
				0,
				FRAME_COUNT - 1
			)
		_:
			var phase_offset := float(posmod(unit_id, FRAME_COUNT)) / IDLE_FPS
			return int(floor((elapsed_time + phase_offset) * IDLE_FPS)) \
				% FRAME_COUNT


func _foot_baseline(row: int) -> float:
	match row:
		MOVE_ROW:
			return 302.0
		ATTACK_ROW:
			return 282.0
		_:
			return 302.0


func _hit_ease(hit_strength: float) -> float:
	return sin(clampf(hit_strength, 0.0, 1.0) * PI * 0.5)


func _hit_modulate(hit_strength: float) -> Color:
	var flash_strength := clampf((hit_strength - 0.25) / 0.75, 0.0, 1.0)
	return Color(
		1.0 + 1.30 * flash_strength,
		1.0 + 0.52 * flash_strength,
		1.0 + 0.30 * flash_strength,
		1.0
	)


func _draw_hit_burst(
	canvas: CanvasItem,
	draw_position: Vector2,
	unit_id: int,
	impact_direction: Vector2,
	hit_strength: float,
	visual_scale: float
) -> void:
	var impact_center := draw_position \
		+ impact_direction * 37.0 * visual_scale \
		- Vector2(0.0, 74.0 * visual_scale)
	var burst_color := Color(1.0, 0.72, 0.28, 0.94 * hit_strength)
	for index in range(6):
		var spread := lerpf(-1.0, 1.0, float(index) / 5.0) \
			+ float(posmod(unit_id, 3) - 1) * 0.06
		var ray_direction := impact_direction.rotated(spread)
		var ray_start := impact_center + ray_direction * 3.0 * visual_scale
		var ray_length := (8.0 + float(index % 3) * 3.0) \
			* visual_scale * _hit_ease(hit_strength)
		canvas.draw_line(
			ray_start,
			ray_start + ray_direction * ray_length,
			burst_color,
			maxf(1.0, 2.0 * visual_scale),
			true
		)
	canvas.draw_circle(
		impact_center,
		maxf(1.5, 3.0 * visual_scale) * _hit_ease(hit_strength),
		Color(1.0, 0.94, 0.76, 0.98 * hit_strength)
	)
