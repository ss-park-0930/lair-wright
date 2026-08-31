extends SceneTree

const SOURCE_PATH := "res://assets/battle/units/goblin_guard/goblin_guard_defeated_sheet_source.png"
const OUTPUT_PATH := "res://assets/battle/units/goblin_guard/goblin_guard_defeated_sheet.png"
const FRAME_SIZE := Vector2i(384, 384)
const FRAME_COUNT := 4
const CONTENT_SIZE := Vector2(352.0, 308.0)
const GROUND_Y := 354
const SOURCE_SPLITS: Array[int] = [0, 416, 849, 1304, 1774]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var source := Image.load_from_file(SOURCE_PATH)
	if source == null or source.is_empty():
		push_error("failed to load defeated sprite source")
		quit(1)
		return
	source.convert(Image.FORMAT_RGBA8)
	_remove_connected_checker_background(source)
	var bounds: Array[Rect2i] = []
	for frame in range(FRAME_COUNT):
		bounds.append(_content_bounds(
			source,
			SOURCE_SPLITS[frame],
			SOURCE_SPLITS[frame + 1]
		))
	var scale_factor := 1000.0
	for bound in bounds:
		scale_factor = minf(
			scale_factor,
			minf(
				CONTENT_SIZE.x / float(bound.size.x),
				CONTENT_SIZE.y / float(bound.size.y)
			)
		)
	var output := Image.create(
		FRAME_SIZE.x * FRAME_COUNT,
		FRAME_SIZE.y,
		false,
		Image.FORMAT_RGBA8
	)
	output.fill(Color.TRANSPARENT)
	for frame in range(FRAME_COUNT):
		var sprite := source.get_region(bounds[frame])
		var target_size := Vector2i(
			maxi(1, int(round(float(sprite.get_width()) * scale_factor))),
			maxi(1, int(round(float(sprite.get_height()) * scale_factor)))
		)
		sprite.resize(target_size.x, target_size.y, Image.INTERPOLATE_LANCZOS)
		var target_position := Vector2i(
			frame * FRAME_SIZE.x + (FRAME_SIZE.x - target_size.x) / 2,
			GROUND_Y - target_size.y
		)
		output.blit_rect(
			sprite,
			Rect2i(Vector2i.ZERO, target_size),
			target_position
		)
	var error := output.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("failed to save defeated sprite sheet: %s" % error_string(error))
		quit(1)
		return
	print(
		"GOBLIN_DEFEATED_SHEET_OK size=%dx%d scale=%.4f"
		% [output.get_width(), output.get_height(), scale_factor]
	)
	quit()


func _remove_connected_checker_background(image: Image) -> void:
	var width := image.get_width()
	var height := image.get_height()
	var visited := PackedByteArray()
	visited.resize(width * height)
	var queue := PackedInt32Array()
	for x in range(width):
		_try_enqueue_background(image, visited, queue, x, 0)
		_try_enqueue_background(image, visited, queue, x, height - 1)
	for y in range(height):
		_try_enqueue_background(image, visited, queue, 0, y)
		_try_enqueue_background(image, visited, queue, width - 1, y)
	var read_index := 0
	while read_index < queue.size():
		var index := queue[read_index]
		read_index += 1
		var x := index % width
		var y := index / width
		_try_enqueue_background(image, visited, queue, x - 1, y)
		_try_enqueue_background(image, visited, queue, x + 1, y)
		_try_enqueue_background(image, visited, queue, x, y - 1)
		_try_enqueue_background(image, visited, queue, x, y + 1)
	for index in queue:
		image.set_pixel(index % width, index / width, Color.TRANSPARENT)


func _try_enqueue_background(
	image: Image,
	visited: PackedByteArray,
	queue: PackedInt32Array,
	x: int,
	y: int
) -> void:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return
	var index := y * image.get_width() + x
	if visited[index] != 0:
		return
	visited[index] = 1
	if not _is_checker_pixel(image.get_pixel(x, y)):
		return
	queue.append(index)


func _is_checker_pixel(color: Color) -> bool:
	var minimum := minf(color.r, minf(color.g, color.b))
	var maximum := maxf(color.r, maxf(color.g, color.b))
	return minimum >= 0.86 and maximum - minimum <= 0.055


func _content_bounds(image: Image, start_x: int, end_x: int) -> Rect2i:
	var minimum := Vector2i(end_x, image.get_height())
	var maximum := Vector2i(start_x - 1, -1)
	for y in range(image.get_height()):
		for x in range(start_x, end_x):
			if image.get_pixel(x, y).a <= 0.01:
				continue
			minimum.x = mini(minimum.x, x)
			minimum.y = mini(minimum.y, y)
			maximum.x = maxi(maximum.x, x)
			maximum.y = maxi(maximum.y, y)
	assert(maximum.x >= minimum.x, "defeated frame has no visible pixels")
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE)
