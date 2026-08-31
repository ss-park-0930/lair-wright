extends SceneTree

const SHEET_PATH := "res://assets/battle/enemies/thornback_crawler/thornback_crawler_sheet.png"
const FRAME_SIZE := Vector2i(384, 512)
const COLUMN_COUNT := 4
const ROW_COUNT := 2
const ALPHA_THRESHOLD := 0.01


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var image := Image.load_from_file(SHEET_PATH)
	if image == null or image.is_empty():
		push_error("failed to load thornback crawler sheet")
		quit(1)
		return
	print("THORNBACK_SHEET size=%dx%d frame=%dx%d" % [
		image.get_width(),
		image.get_height(),
		FRAME_SIZE.x,
		FRAME_SIZE.y,
	])
	for row in range(ROW_COUNT):
		for column in range(COLUMN_COUNT):
			var bounds := _find_alpha_bounds(image, column, row)
			var margins := Vector4i(
				bounds.position.x,
				bounds.position.y,
				FRAME_SIZE.x - bounds.end.x,
				FRAME_SIZE.y - bounds.end.y
			)
			print(
				"row=%d frame=%d bbox=(%d,%d %dx%d) margins=(L%d T%d R%d B%d)"
				% [
					row,
					column,
					bounds.position.x,
					bounds.position.y,
					bounds.size.x,
					bounds.size.y,
					margins.x,
					margins.y,
					margins.z,
					margins.w,
				]
			)
	quit()


func _find_alpha_bounds(image: Image, column: int, row: int) -> Rect2i:
	var origin := Vector2i(column * FRAME_SIZE.x, row * FRAME_SIZE.y)
	var minimum := FRAME_SIZE
	var maximum := Vector2i(-1, -1)
	for y in range(FRAME_SIZE.y):
		for x in range(FRAME_SIZE.x):
			if image.get_pixelv(origin + Vector2i(x, y)).a <= ALPHA_THRESHOLD:
				continue
			minimum.x = mini(minimum.x, x)
			minimum.y = mini(minimum.y, y)
			maximum.x = maxi(maximum.x, x)
			maximum.y = maxi(maximum.y, y)
	assert(maximum.x >= minimum.x, "sprite frame has no visible pixels")
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE)
