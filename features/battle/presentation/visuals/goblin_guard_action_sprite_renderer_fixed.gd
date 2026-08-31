class_name GoblinGuardActionSpriteRendererFixed
extends GoblinGuardActionSpriteRenderer

const SOURCE_GUTTER_END := Vector2(8.0, 2.0)
const IDLE_SOURCE_LEFT := 96.0
const MOVE_SOURCE_LEFT := 76.0
const ATTACK_SOURCE_LEFT := 8.0


## Keeps the body pivot stable while clipping the rear weapon from non-attack rows.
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
	var source_left := _source_left_for_row(row)
	var source_start := Vector2(source_left, SOURCE_GUTTER_END.y)
	var source_rect := Rect2(
		Vector2(float(frame) * FRAME_SIZE.x, float(row) * FRAME_SIZE.y)
			+ source_start,
		FRAME_SIZE - source_start - SOURCE_GUTTER_END
	)
	var destination_rect := Rect2(
		Vector2(
			(source_left - FRAME_SIZE.x * 0.5) * FRAME_DRAW_SCALE,
			-(
				_foot_baseline(row) - SOURCE_GUTTER_END.y
			) * FRAME_DRAW_SCALE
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


func _source_left_for_row(row: int) -> float:
	match row:
		MOVE_ROW:
			return MOVE_SOURCE_LEFT
		ATTACK_ROW:
			return ATTACK_SOURCE_LEFT
		_:
			return IDLE_SOURCE_LEFT
