class_name GoblinGuardDefeatSpriteRenderer
extends GoblinGuardActionSpriteRendererFixed

const DEFEATED_SPRITE_SHEET: Texture2D = preload(
	"res://assets/battle/units/goblin_guard/goblin_guard_defeated_sheet.png"
)
const DEFEATED_FRAME_SIZE := Vector2(384.0, 384.0)
const DEFEATED_SOURCE_GUTTER := Vector2(2.0, 2.0)
const DEFEATED_FRAME_DRAW_SCALE := 0.55
const DEFEATED_FOOT_BASELINE := 354.0
const DEFEATED_FRAME_COUNT := 4
const DEFEATED_ANIMATION_DURATION := 0.72


## Draws the active action rows or a one-shot collapse that holds its last frame.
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
	if action_kind != UnitActionKind.Type.DEFEATED:
		super.draw(
			canvas,
			position,
			unit_id,
			action_kind,
			action_progress,
			movement_cycle,
			elapsed_time,
			facing_direction,
			visual_scale,
			hit_progress
		)
		return
	_draw_defeated(
		canvas,
		position,
		unit_id,
		action_progress,
		facing_direction,
		visual_scale,
		hit_progress
	)


func _draw_defeated(
	canvas: CanvasItem,
	position: Vector2,
	unit_id: int,
	defeat_progress: float,
	facing_direction: Vector2,
	visual_scale: float,
	hit_progress: float
) -> void:
	var frame := clampi(
		int(floor(
			clampf(defeat_progress, 0.0, 1.0) * DEFEATED_FRAME_COUNT
		)),
		0,
		DEFEATED_FRAME_COUNT - 1
	)
	var source_rect := Rect2(
		Vector2(float(frame) * DEFEATED_FRAME_SIZE.x, 0.0)
			+ DEFEATED_SOURCE_GUTTER,
		DEFEATED_FRAME_SIZE - DEFEATED_SOURCE_GUTTER * 2.0
	)
	var destination_rect := Rect2(
		Vector2(
			-source_rect.size.x * DEFEATED_FRAME_DRAW_SCALE * 0.5,
			-(DEFEATED_FOOT_BASELINE - DEFEATED_SOURCE_GUTTER.y)
				* DEFEATED_FRAME_DRAW_SCALE
		),
		source_rect.size * DEFEATED_FRAME_DRAW_SCALE
	)
	var hit_strength := clampf(hit_progress, 0.0, 1.0)
	var impact_direction := -facing_direction.normalized()
	if impact_direction.length_squared() <= 0.000001:
		impact_direction = Vector2.RIGHT
	var draw_position := position \
		+ impact_direction * HIT_RECOIL_DISTANCE * _hit_ease(hit_strength) \
			* visual_scale
	var horizontal_scale := -visual_scale \
		if facing_direction.x < -0.001 else visual_scale
	canvas.draw_set_transform(
		draw_position,
		0.0,
		Vector2(horizontal_scale, visual_scale)
	)
	canvas.draw_texture_rect_region(
		DEFEATED_SPRITE_SHEET,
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
			impact_direction,
			hit_strength,
			visual_scale
		)
