class_name TileBuffIconRenderer
extends RefCounted

const BENEFICIAL_COLOR := Color("35a96b")
const HARMFUL_COLOR := Color("d95555")
const ALLY_BORDER_COLOR := Color("55bfe8")
const ENEMY_BORDER_COLOR := Color("f0a23c")
const GLYPH_COLOR := Color("f8f3e8")


## Draws a compact stat glyph with redundant target and increase/decrease cues.
static func draw_icon(
	target: CanvasItem,
	rect: Rect2,
	buff_id: StringName,
	buff_type: DungeonMapTileBuffType.Value,
	alpha: float = 1.0
) -> void:
	if target == null or rect.size.x < 5.0 or rect.size.y < 5.0:
		return
	var beneficial := _is_beneficial(buff_type)
	var fill_color := BENEFICIAL_COLOR if beneficial else HARMFUL_COLOR
	fill_color.a = 0.92 * alpha
	var border_color := ALLY_BORDER_COLOR if _targets_allies(buff_type) \
		else ENEMY_BORDER_COLOR
	border_color.a *= alpha
	target.draw_rect(rect, Color(0.08, 0.07, 0.06, 0.82 * alpha), true)
	target.draw_rect(rect.grow(-1.0), fill_color, true)
	target.draw_rect(rect, border_color, false, maxf(1.0, rect.size.x * 0.08))

	var authored := TileBuffAuthoringDefinition.from_buff_id(buff_id)
	var glyph_rect := rect.grow(-maxf(1.5, rect.size.x * 0.17))
	var glyph_color := GLYPH_COLOR
	glyph_color.a *= alpha
	if authored == null:
		_draw_generic_glyph(target, glyph_rect, glyph_color)
	else:
		_draw_effect_glyph(target, glyph_rect, authored.effect, glyph_color)
	_draw_sign(target, rect, beneficial, alpha)


static func _draw_effect_glyph(
	target: CanvasItem,
	rect: Rect2,
	effect: TileBuffAuthoringDefinition.Effect,
	color: Color
) -> void:
	match effect:
		TileBuffAuthoringDefinition.Effect.PHYSICAL_ATTACK:
			_draw_sword(target, rect, color, false)
		TileBuffAuthoringDefinition.Effect.MAGIC_ATTACK:
			_draw_magic_spark(target, rect, color)
		TileBuffAuthoringDefinition.Effect.PHYSICAL_DEFENSE:
			_draw_shield(target, rect, color, false)
		TileBuffAuthoringDefinition.Effect.MAGIC_DEFENSE:
			_draw_shield(target, rect, color, true)
		TileBuffAuthoringDefinition.Effect.ATTACK_SPEED:
			_draw_sword(target, rect, color, true)
		TileBuffAuthoringDefinition.Effect.MOVE_SPEED:
			_draw_move_arrow(target, rect, color)


static func _draw_sword(
	target: CanvasItem,
	rect: Rect2,
	color: Color,
	with_speed_lines: bool
) -> void:
	var center := rect.get_center()
	var scale := minf(rect.size.x, rect.size.y)
	var from := center + Vector2(-0.25, 0.25) * scale
	var to := center + Vector2(0.26, -0.26) * scale
	var width := maxf(1.0, scale * 0.12)
	target.draw_line(from, to, color, width, true)
	var guard_center := from + Vector2(0.08, -0.08) * scale
	target.draw_line(
		guard_center + Vector2(-0.12, -0.12) * scale,
		guard_center + Vector2(0.12, 0.12) * scale,
		color,
		width,
		true
	)
	if not with_speed_lines:
		return
	for offset: float in [-0.14, 0.04]:
		var y: float = center.y + offset * scale
		target.draw_line(
			Vector2(rect.position.x, y),
			Vector2(center.x - 0.05 * scale, y),
			color,
			maxf(1.0, width * 0.65),
			true
		)


static func _draw_magic_spark(target: CanvasItem, rect: Rect2, color: Color) -> void:
	var center := rect.get_center()
	var scale := minf(rect.size.x, rect.size.y)
	var width := maxf(1.0, scale * 0.1)
	for direction: Vector2 in [
		Vector2.RIGHT,
		Vector2.DOWN,
		Vector2(1.0, 1.0).normalized(),
		Vector2(1.0, -1.0).normalized(),
	]:
		var extent := scale * (0.3 if absf(direction.x) == 1.0 or absf(direction.y) == 1.0 else 0.22)
		target.draw_line(center - direction * extent, center + direction * extent, color, width, true)


static func _draw_shield(
	target: CanvasItem,
	rect: Rect2,
	color: Color,
	with_magic_mark: bool
) -> void:
	var center := rect.get_center()
	var scale := minf(rect.size.x, rect.size.y)
	var points := PackedVector2Array([
		center + Vector2(-0.27, -0.25) * scale,
		center + Vector2(0.27, -0.25) * scale,
		center + Vector2(0.22, 0.12) * scale,
		center + Vector2(0.0, 0.32) * scale,
		center + Vector2(-0.22, 0.12) * scale,
		center + Vector2(-0.27, -0.25) * scale,
	])
	target.draw_polyline(points, color, maxf(1.0, scale * 0.1), true)
	if with_magic_mark:
		target.draw_circle(center, maxf(1.0, scale * 0.09), color)


static func _draw_move_arrow(target: CanvasItem, rect: Rect2, color: Color) -> void:
	var center := rect.get_center()
	var scale := minf(rect.size.x, rect.size.y)
	var width := maxf(1.0, scale * 0.11)
	var start := center + Vector2(-0.3, 0.0) * scale
	var end := center + Vector2(0.28, 0.0) * scale
	target.draw_line(start, end, color, width, true)
	target.draw_line(end, end + Vector2(-0.16, -0.16) * scale, color, width, true)
	target.draw_line(end, end + Vector2(-0.16, 0.16) * scale, color, width, true)


static func _draw_generic_glyph(target: CanvasItem, rect: Rect2, color: Color) -> void:
	var center := rect.get_center()
	var scale := minf(rect.size.x, rect.size.y)
	var points := PackedVector2Array([
		center + Vector2(0.0, -0.28) * scale,
		center + Vector2(0.28, 0.0) * scale,
		center + Vector2(0.0, 0.28) * scale,
		center + Vector2(-0.28, 0.0) * scale,
		center + Vector2(0.0, -0.28) * scale,
	])
	target.draw_polyline(points, color, maxf(1.0, scale * 0.1), true)


static func _draw_sign(
	target: CanvasItem,
	rect: Rect2,
	beneficial: bool,
	alpha: float
) -> void:
	var scale := minf(rect.size.x, rect.size.y)
	var radius := maxf(1.8, scale * 0.2)
	var center := rect.end - Vector2.ONE * (radius + 0.7)
	var background := Color(0.05, 0.04, 0.03, 0.92 * alpha)
	var color := GLYPH_COLOR
	color.a *= alpha
	target.draw_circle(center, radius, background)
	var half_width := radius * 0.55
	var line_width := maxf(1.0, radius * 0.34)
	target.draw_line(
		center - Vector2(half_width, 0.0),
		center + Vector2(half_width, 0.0),
		color,
		line_width,
		true
	)
	if beneficial:
		target.draw_line(
			center - Vector2(0.0, half_width),
			center + Vector2(0.0, half_width),
			color,
			line_width,
			true
		)


static func _is_beneficial(buff_type: DungeonMapTileBuffType.Value) -> bool:
	return buff_type in [
		DungeonMapTileBuffType.Value.ALLY_BENEFICIAL,
		DungeonMapTileBuffType.Value.ENEMY_BENEFICIAL,
	]


static func _targets_allies(buff_type: DungeonMapTileBuffType.Value) -> bool:
	return buff_type in [
		DungeonMapTileBuffType.Value.ALLY_BENEFICIAL,
		DungeonMapTileBuffType.Value.ALLY_HARMFUL,
	]
