extends SceneTree

const ORIGINAL_SHEET_PATH := (
	"res://assets/battle/enemies/thornback_crawler/thornback_crawler_sheet.png"
)
const IDLE_SOURCE_PATH := (
	"res://assets/battle/enemies/thornback_crawler/generated_sources/"
	+ "thornback_crawler_idle_source.png"
)
const DEFEATED_SOURCE_PATH := (
	"res://assets/battle/enemies/thornback_crawler/generated_sources/"
	+ "thornback_crawler_defeated_source.png"
)
const OUTPUT_PATH := (
	"res://assets/battle/enemies/thornback_crawler/thornback_crawler_sheet_v2.png"
)
const FRAME_SIZE := Vector2i(512, 512)
const ORIGINAL_FRAME_SIZE := Vector2i(384, 512)
const FRAME_COUNT := 4
const ROW_COUNT := 4
const MINIMUM_MARGIN := 32
const GENERATED_CONTENT_SIZE := Vector2(416.0, 320.0)
const GENERATED_CENTER_X := 256
const IDLE_GROUND_Y := 421
const DEFEATED_GROUND_Y: Array[int] = [421, 430, 440, 448]
const MOVE_OFFSET := Vector2i(64, 12)
const ATTACK_OFFSET := Vector2i(64, 72)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var original := _load_rgba(ORIGINAL_SHEET_PATH)
	var idle_source := _load_rgba(IDLE_SOURCE_PATH)
	var defeated_source := _load_rgba(DEFEATED_SOURCE_PATH)
	if original.is_empty() or idle_source.is_empty() or defeated_source.is_empty():
		quit(1)
		return
	if original.get_size() != Vector2i(1536, 1024):
		push_error("unexpected original Thornback Crawler sheet size")
		quit(1)
		return
	_remove_connected_checker_background(idle_source)
	_remove_connected_checker_background(defeated_source)
	_remove_white_matte(idle_source)
	_remove_white_matte(defeated_source)
	var idle_bounds := _quarter_bounds(idle_source)
	var defeated_bounds := _quarter_bounds(defeated_source)
	var generated_scale := _generated_scale(idle_bounds, defeated_bounds)
	var output := Image.create(
		FRAME_SIZE.x * FRAME_COUNT,
		FRAME_SIZE.y * ROW_COUNT,
		false,
		Image.FORMAT_RGBA8
	)
	output.fill(Color.TRANSPARENT)
	_copy_original_row(output, original, 0, 1, MOVE_OFFSET, 500)
	_copy_original_row(output, original, 1, 2, ATTACK_OFFSET, 440)
	_transfer_attack_frame_three_left_overflow(output)
	_copy_generated_row(
		output,
		idle_source,
		idle_bounds,
		0,
		generated_scale,
		[IDLE_GROUND_Y, IDLE_GROUND_Y, IDLE_GROUND_Y, IDLE_GROUND_Y]
	)
	_copy_generated_row(
		output,
		defeated_source,
		defeated_bounds,
		3,
		generated_scale,
		DEFEATED_GROUND_Y
	)
	_remove_output_white_remnants(output)
	if not _validate_layout(output):
		quit(1)
		return
	var error := output.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("failed to save Thornback Crawler v2 sheet: %s" % error_string(error))
		quit(1)
		return
	print(
		"THORNBACK_CRAWLER_V2_SHEET_OK size=%dx%d scale=%.4f"
		% [output.get_width(), output.get_height(), generated_scale]
	)
	quit()


func _load_rgba(path: String) -> Image:
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		push_error("failed to load image: %s" % path)
		return Image.new()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _quarter_bounds(image: Image) -> Array[Rect2i]:
	var bounds: Array[Rect2i] = []
	for frame in range(FRAME_COUNT):
		var start_x := int(round(float(frame * image.get_width()) / FRAME_COUNT))
		var end_x := int(round(float((frame + 1) * image.get_width()) / FRAME_COUNT))
		bounds.append(_content_bounds(image, start_x, end_x, 0, image.get_height()))
	return bounds


func _generated_scale(
	idle_bounds: Array[Rect2i],
	defeated_bounds: Array[Rect2i]
) -> float:
	var result := 1000.0
	for bound in idle_bounds + defeated_bounds:
		result = minf(
			result,
			minf(
				GENERATED_CONTENT_SIZE.x / float(bound.size.x),
				GENERATED_CONTENT_SIZE.y / float(bound.size.y)
			)
		)
	return result


func _copy_original_row(
	output: Image,
	original: Image,
	source_row: int,
	target_row: int,
	offset: Vector2i,
	copy_height: int
) -> void:
	for frame in range(FRAME_COUNT):
		var source_position := Vector2i(
			frame * ORIGINAL_FRAME_SIZE.x,
			source_row * ORIGINAL_FRAME_SIZE.y
		)
		var target_position := Vector2i(
			frame * FRAME_SIZE.x + offset.x,
			target_row * FRAME_SIZE.y + offset.y
		)
		output.blit_rect(
			original,
			Rect2i(source_position, Vector2i(ORIGINAL_FRAME_SIZE.x, copy_height)),
			target_position
		)



func _transfer_attack_frame_three_left_overflow(image: Image) -> void:
	const ATTACK_ROW := 2
	const SOURCE_FRAME_INDEX := 1
	const TARGET_FRAME_INDEX := 2
	const ORIGINAL_CELL_WIDTH := 384
	const SEED := Vector2i(256, 256)
	var source_origin := Vector2i(
		SOURCE_FRAME_INDEX * FRAME_SIZE.x,
		ATTACK_ROW * FRAME_SIZE.y
	)
	var target_origin := Vector2i(
		TARGET_FRAME_INDEX * FRAME_SIZE.x,
		ATTACK_ROW * FRAME_SIZE.y
	)
	assert(
		image.get_pixelv(source_origin + SEED).a > 0.01,
		"attack frame two connectivity seed must be inside the spider"
	)
	var visited := PackedByteArray()
	visited.resize(FRAME_SIZE.x * FRAME_SIZE.y)
	var queue := PackedInt32Array()
	var seed_index := SEED.y * FRAME_SIZE.x + SEED.x
	visited[seed_index] = 1
	queue.append(seed_index)
	var read_index := 0
	while read_index < queue.size():
		var index := queue[read_index]
		read_index += 1
		var local_x := index % FRAME_SIZE.x
		var local_y := index / FRAME_SIZE.x
		for offset_y in range(-1, 2):
			for offset_x in range(-1, 2):
				if offset_x == 0 and offset_y == 0:
					continue
				var neighbor_x := local_x + offset_x
				var neighbor_y := local_y + offset_y
				if (
					neighbor_x < 0
					or neighbor_y < 0
					or neighbor_x >= FRAME_SIZE.x
					or neighbor_y >= FRAME_SIZE.y
				):
					continue
				var neighbor_index := (
					neighbor_y * FRAME_SIZE.x + neighbor_x
				)
				if visited[neighbor_index] != 0:
					continue
				visited[neighbor_index] = 1
				if image.get_pixel(
					source_origin.x + neighbor_x,
					source_origin.y + neighbor_y
				).a <= 0.01:
					continue
				queue.append(neighbor_index)
	var transferred_pixel_count := 0
	var discarded_pixel_count := 0
	for local_y in range(FRAME_SIZE.y):
		for local_x in range(FRAME_SIZE.x):
			var index := local_y * FRAME_SIZE.x + local_x
			if visited[index] != 0:
				continue
			var source_position := source_origin + Vector2i(local_x, local_y)
			var color := image.get_pixelv(source_position)
			if color.a <= 0.01:
				continue
			if local_x >= ORIGINAL_CELL_WIDTH:
				var target_local_x := local_x - ORIGINAL_CELL_WIDTH
				var target_position := target_origin + Vector2i(
					target_local_x,
					local_y
				)
				image.set_pixelv(target_position, color)
				transferred_pixel_count += 1
			else:
				discarded_pixel_count += 1
			image.set_pixelv(source_position, Color.TRANSPARENT)
	assert(
		transferred_pixel_count > 0
		and transferred_pixel_count < queue.size(),
		"overflow transfer must move pixels and preserve the main attack sprite"
	)
	print(
		"ATTACK_FRAME_THREE_OVERFLOW_TRANSFERRED "
		+ "pixels=%d discarded=%d main_pixels=%d"
		% [
			transferred_pixel_count,
			discarded_pixel_count,
			queue.size()
		]
	)


func _copy_generated_row(
	output: Image,
	source: Image,
	bounds: Array[Rect2i],
	target_row: int,
	scale_factor: float,
	ground_y_by_frame: Array[int]
) -> void:
	for frame in range(FRAME_COUNT):
		var sprite := source.get_region(bounds[frame])
		var target_size := Vector2i(
			maxi(1, int(round(float(sprite.get_width()) * scale_factor))),
			maxi(1, int(round(float(sprite.get_height()) * scale_factor)))
		)
		sprite.resize(target_size.x, target_size.y, Image.INTERPOLATE_LANCZOS)
		var target_position := Vector2i(
			frame * FRAME_SIZE.x + GENERATED_CENTER_X - target_size.x / 2,
			target_row * FRAME_SIZE.y + ground_y_by_frame[frame] - target_size.y
		)
		output.blit_rect(
			sprite,
			Rect2i(Vector2i.ZERO, target_size),
			target_position
		)



func _remove_output_white_remnants(image: Image) -> void:
	var removed_pixel_count := 0
	for row in [0, 3]:
		var start_y: int = row * FRAME_SIZE.y
		var end_y: int = start_y + FRAME_SIZE.y
		for y in range(start_y, end_y):
			for x in range(image.get_width()):
				var color := image.get_pixel(x, y)
				if color.a <= 0.01:
					continue
				var minimum := minf(color.r, minf(color.g, color.b))
				var maximum := maxf(color.r, maxf(color.g, color.b))
				if minimum < 0.75 or maximum - minimum > 0.12:
					continue
				image.set_pixel(x, y, Color.TRANSPARENT)
				removed_pixel_count += 1
	print("OUTPUT_WHITE_REMNANTS_REMOVED pixels=%d" % removed_pixel_count)


func _validate_layout(image: Image) -> bool:
	if image.get_size() != FRAME_SIZE * Vector2i(FRAME_COUNT, ROW_COUNT):
		push_error("v2 sheet is not 2048x2048")
		return false
	for row in range(ROW_COUNT):
		for frame in range(FRAME_COUNT):
			var start := Vector2i(frame * FRAME_SIZE.x, row * FRAME_SIZE.y)
			var bound := _content_bounds(
				image,
				start.x,
				start.x + FRAME_SIZE.x,
				start.y,
				start.y + FRAME_SIZE.y
			)
			var local_min := bound.position - start
			var local_max := bound.end - start
			var margins := Vector4i(
				local_min.x,
				local_min.y,
				FRAME_SIZE.x - local_max.x,
				FRAME_SIZE.y - local_max.y
			)
			print(
				"row=%d frame=%d bounds=%s margins=%s"
				% [row, frame, bound, margins]
			)
			if mini(mini(margins.x, margins.y), mini(margins.z, margins.w)) \
					< MINIMUM_MARGIN:
				push_error("frame margin is smaller than 32px: row=%d frame=%d" % [row, frame])
				return false
	return true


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
	var enclosed_checker_pixel_count := 0
	for y in range(height):
		for x in range(width):
			var color: Color = image.get_pixel(x, y)
			if color.a <= 0.01 or not _is_checker_pixel(color):
				continue
			image.set_pixel(x, y, Color.TRANSPARENT)
			enclosed_checker_pixel_count += 1
	print("ENCLOSED_CHECKER_REMOVED pixels=%d" % enclosed_checker_pixel_count)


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
	return minimum >= 0.78 and maximum - minimum <= 0.10



func _remove_white_matte(image: Image) -> void:
	var source: Image = image.duplicate()
	var corrected_pixel_count := 0
	const BACKGROUND_LEVEL := 0.97
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color: Color = source.get_pixel(x, y)
			if color.a <= 0.01:
				continue
			if not _has_transparent_pixel_nearby(source, x, y):
				continue
			var minimum := minf(color.r, minf(color.g, color.b))
			var restored_alpha := clampf(
				1.0 - minimum / BACKGROUND_LEVEL,
				0.0,
				1.0
			)
			if restored_alpha >= 0.995:
				continue
			if restored_alpha <= 0.025:
				image.set_pixel(x, y, Color.TRANSPARENT)
				corrected_pixel_count += 1
				continue
			var background_contribution := (
				BACKGROUND_LEVEL * (1.0 - restored_alpha)
			)
			image.set_pixel(
				x,
				y,
				Color(
					clampf(
						(color.r - background_contribution) / restored_alpha,
						0.0,
						1.0
					),
					clampf(
						(color.g - background_contribution) / restored_alpha,
						0.0,
						1.0
					),
					clampf(
						(color.b - background_contribution) / restored_alpha,
						0.0,
						1.0
					),
					restored_alpha
				)
			)
			corrected_pixel_count += 1
	print("WHITE_MATTE_REMOVED pixels=%d" % corrected_pixel_count)


func _has_transparent_pixel_nearby(image: Image, x: int, y: int) -> bool:
	const RADIUS := 2
	var start_x := maxi(0, x - RADIUS)
	var end_x := mini(image.get_width(), x + RADIUS + 1)
	var start_y := maxi(0, y - RADIUS)
	var end_y := mini(image.get_height(), y + RADIUS + 1)
	for sample_y in range(start_y, end_y):
		for sample_x in range(start_x, end_x):
			if image.get_pixel(sample_x, sample_y).a <= 0.01:
				return true
	return false


func _content_bounds(
	image: Image,
	start_x: int,
	end_x: int,
	start_y: int,
	end_y: int
) -> Rect2i:
	var minimum := Vector2i(end_x, end_y)
	var maximum := Vector2i(start_x - 1, start_y - 1)
	for y in range(start_y, end_y):
		for x in range(start_x, end_x):
			if image.get_pixel(x, y).a <= 0.01:
				continue
			minimum.x = mini(minimum.x, x)
			minimum.y = mini(minimum.y, y)
			maximum.x = maxi(maximum.x, x)
			maximum.y = maxi(maximum.y, y)
	assert(maximum.x >= minimum.x, "sprite frame has no visible pixels")
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE)


















