extends SceneTree

const SHEET_PATH := "res://assets/battle/units/goblin_guard/goblin_guard_full_sheet.png"
const FRAME_WIDTH := 384
const COLUMN_COUNT := 4
const ROW_COUNT := 3
const NORMALIZED_ROWS := 2
const TARGET_CENTER_X := 212.0
const TARGET_BOTTOMS := [287, 263]
const ALPHA_THRESHOLD := 0.05


func _initialize() -> void:
	_normalize.call_deferred()


func _normalize() -> void:
	var path := ProjectSettings.globalize_path(SHEET_PATH)
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		push_error("repacked goblin sprite sheet could not be loaded")
		quit(1)
		return
	image.convert(Image.FORMAT_RGBA8)
	for row in range(NORMALIZED_ROWS):
		var row_start := int(floor(float(row) * image.get_height() / ROW_COUNT))
		var row_end := int(floor(float(row + 1) * image.get_height() / ROW_COUNT))
		var row_height := row_end - row_start
		for frame in range(COLUMN_COUNT):
			var cell_rect := Rect2i(
				frame * FRAME_WIDTH,
				row_start,
				FRAME_WIDTH,
				row_height
			)
			var cell := image.get_region(cell_rect)
			var bounds := _opaque_bounds(cell)
			if bounds.size == Vector2i.ZERO:
				continue
			var center_x := float(bounds.position.x) + float(bounds.size.x) * 0.5
			var bottom := bounds.position.y + bounds.size.y
			var offset := Vector2i(
				int(round(TARGET_CENTER_X - center_x)),
				TARGET_BOTTOMS[row] - bottom
			)
			image.fill_rect(cell_rect, Color.TRANSPARENT)
			image.blit_rect(
				cell,
				Rect2i(Vector2i.ZERO, cell.get_size()),
				cell_rect.position + offset
			)
	var error := image.save_png(path)
	if error != OK:
		push_error("normalized goblin sprite sheet could not be saved: %s" % error_string(error))
		quit(1)
		return
	print("GOBLIN_SPRITE_SHEET_NORMALIZED")
	quit()


func _opaque_bounds(image: Image) -> Rect2i:
	var minimum := Vector2i(image.get_width(), image.get_height())
	var maximum := Vector2i(-1, -1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a <= ALPHA_THRESHOLD:
				continue
			minimum.x = mini(minimum.x, x)
			minimum.y = mini(minimum.y, y)
			maximum.x = maxi(maximum.x, x)
			maximum.y = maxi(maximum.y, y)
	if maximum.x < minimum.x or maximum.y < minimum.y:
		return Rect2i()
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE)
