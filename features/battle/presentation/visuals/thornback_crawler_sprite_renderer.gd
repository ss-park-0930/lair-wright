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
const HIT_EFFECT_DURATION := 0.18
const HIT_RECOIL_DISTANCE := 4.0
const HIT_IMPACT_DISTANCE := 24.0


## Draws one atlas frame using the enemy simulation's movement and attack state.
func draw(
	canvas: CanvasItem,
	position: Vector2,
	enemy_id: int,
	is_attacking: bool,
	attack_cooldown: float,
	elapsed_time: float,
	movement_direction: Vector2,
	visual_scale: float,
	hit_progress: float = 0.0,
	hit_recoil_direction: Vector2 = Vector2.ZERO
) -> void:
	var hit_strength := clampf(hit_progress, 0.0, 1.0)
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
	var recoil_direction := _hit_recoil_direction(
		hit_recoil_direction,
		movement_direction
	)
	draw_position += recoil_direction * HIT_RECOIL_DISTANCE \
		* _hit_ease(hit_strength) * visual_scale
	var hit_squash := 0.05 * hit_strength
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
			enemy_id,
			recoil_direction,
			hit_strength,
			visual_scale
		)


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


func _hit_recoil_direction(
	requested_direction: Vector2,
	movement_direction: Vector2
) -> Vector2:
	if requested_direction.length_squared() > 0.000001:
		return requested_direction.normalized()
	if movement_direction.length_squared() > 0.000001:
		return -movement_direction.normalized()
	return Vector2.LEFT


func _hit_ease(hit_strength: float) -> float:
	return sin(clampf(hit_strength, 0.0, 1.0) * PI * 0.5)


func _hit_modulate(hit_strength: float) -> Color:
	var flash_strength := clampf(
		(hit_strength - 0.28) / 0.72,
		0.0,
		1.0
	)
	return Color(
		1.0 + 1.45 * flash_strength,
		1.0 + 0.58 * flash_strength,
		1.0 + 0.38 * flash_strength,
		1.0
	)


func _draw_hit_burst(
	canvas: CanvasItem,
	draw_position: Vector2,
	enemy_id: int,
	recoil_direction: Vector2,
	hit_strength: float,
	visual_scale: float
) -> void:
	var impact_direction := -recoil_direction
	var impact_center := draw_position \
		+ impact_direction * HIT_IMPACT_DISTANCE * visual_scale \
		- Vector2(0.0, 16.0 * visual_scale)
	var angle_offset := float(posmod(enemy_id, 5) - 2) * 0.07
	var burst_color := Color(1.0, 0.72, 0.28, 0.92 * hit_strength)
	for index in range(5):
		var spread := lerpf(-1.05, 1.05, float(index) / 4.0) + angle_offset
		var ray_direction := impact_direction.rotated(spread)
		var ray_start := impact_center + ray_direction * 3.0 * visual_scale
		var ray_length := (8.0 + float((enemy_id + index) % 4) * 2.0) \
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
		maxf(1.5, 2.6 * visual_scale) * _hit_ease(hit_strength),
		Color(1.0, 0.94, 0.76, 0.96 * hit_strength)
	)
