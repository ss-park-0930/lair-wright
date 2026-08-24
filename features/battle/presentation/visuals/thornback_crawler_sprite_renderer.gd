class_name ThornbackCrawlerSpriteRenderer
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
const WALK_FRAME_COUNT := 4
const WALK_FPS := 7.0
const ATTACK_RECOVERY_THRESHOLD := 1.12
const ATTACK_WINDUP_THRESHOLD := 0.36
const ATTACK_STRIKE_THRESHOLD := 0.18


## Draws one atlas frame using the enemy simulation's movement and attack state.
func draw(
	canvas: CanvasItem,
	position: Vector2,
	enemy_id: int,
	is_attacking: bool,
	attack_cooldown: float,
	elapsed_time: float,
	movement_direction: Vector2,
	visual_scale: float
) -> void:
	var frame := _walk_frame(enemy_id, elapsed_time)
	var row := 0
	if is_attacking:
		frame = _attack_frame(attack_cooldown)
		row = 1

	var source_rect := Rect2(
		Vector2(float(frame) * FRAME_SIZE.x, float(row) * FRAME_SIZE.y)
			+ SOURCE_GUTTER_START,
		FRAME_SIZE - SOURCE_GUTTER_START - SOURCE_GUTTER_END
	)
	var frame_offset := SOURCE_GUTTER_START * FRAME_DRAW_SCALE
	if is_attacking:
		frame_offset.y += (
			WALK_FOOT_BASELINE_Y - ATTACK_FOOT_BASELINE_Y
		) * FRAME_DRAW_SCALE.y
	var destination_rect := Rect2(
		-DRAW_SIZE * 0.5 + frame_offset,
		source_rect.size * FRAME_DRAW_SCALE
	)
	var horizontal_scale := -visual_scale if movement_direction.x < -0.001 else visual_scale
	var draw_position := position
	if is_attacking and movement_direction.length_squared() > 0.000001:
		draw_position += movement_direction.normalized() \
			* _attack_lunge_distance(frame) * visual_scale
	canvas.draw_set_transform(draw_position, 0.0, Vector2(horizontal_scale, visual_scale))
	canvas.draw_texture_rect_region(
		SPRITE_SHEET,
		destination_rect,
		source_rect,
		Color.WHITE,
		false,
		true
	)
	canvas.draw_set_transform(Vector2.ZERO)


func _walk_frame(enemy_id: int, elapsed_time: float) -> int:
	var animation_offset := float(enemy_id % WALK_FRAME_COUNT) / WALK_FPS
	return int(floor((elapsed_time + animation_offset) * WALK_FPS)) % WALK_FRAME_COUNT


func _attack_frame(attack_cooldown: float) -> int:
	if attack_cooldown >= ATTACK_RECOVERY_THRESHOLD:
		return 3
	if attack_cooldown <= ATTACK_STRIKE_THRESHOLD:
		return 2
	if attack_cooldown <= ATTACK_WINDUP_THRESHOLD:
		return 1
	return 0


func _attack_lunge_distance(frame: int) -> float:
	match frame:
		1:
			return 2.0
		2:
			return 14.0
		3:
			return 6.0
		_:
			return 0.0
