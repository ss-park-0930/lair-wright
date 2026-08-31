class_name ThornbackCrawlerActionSpriteRenderer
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
const ATTACK_LUNGE_DISTANCE := 32.0


## Draws the spider directly from the runtime unit action and its progress.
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
	var row := 1 if attacking else 0
	var frame := _attack_frame(action_progress) \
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
	if attacking:
		draw_position += direction \
			* sin(clampf(action_progress, 0.0, 1.0) * PI) \
			* ATTACK_LUNGE_DISTANCE * visual_scale
	var horizontal_scale := -visual_scale \
		if direction.x < -0.001 else visual_scale
	canvas.draw_set_transform(
		draw_position,
		0.0,
		Vector2(horizontal_scale, visual_scale)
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


func _walk_frame(unit_id: int, elapsed_time: float) -> int:
	var phase_offset := float(posmod(unit_id, FRAME_COUNT)) / WALK_FPS
	return int(floor((elapsed_time + phase_offset) * WALK_FPS)) % FRAME_COUNT


func _attack_frame(action_progress: float) -> int:
	return clampi(
		int(floor(clampf(action_progress, 0.0, 1.0) * FRAME_COUNT)),
		0,
		FRAME_COUNT - 1
	)
