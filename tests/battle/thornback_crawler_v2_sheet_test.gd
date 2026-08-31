extends SceneTree

const ORIGINAL_PATH := (
	"res://assets/battle/enemies/thornback_crawler/thornback_crawler_sheet.png"
)
const V2_PATH := (
	"res://assets/battle/enemies/thornback_crawler/thornback_crawler_sheet_v2.png"
)
const FRAME_SIZE := Vector2i(512, 512)
const ORIGINAL_FRAME_SIZE := Vector2i(384, 512)
const SHEET_SIZE := Vector2i(2048, 2048)
const FRAME_COUNT := 4
const ROW_COUNT := 4
const MINIMUM_MARGIN := 32
const MOVE_OFFSET := Vector2i(64, 12)
const ATTACK_OFFSET := Vector2i(64, 72)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var original := Image.load_from_file(ORIGINAL_PATH)
	var sheet := Image.load_from_file(V2_PATH)
	assert(original != null and not original.is_empty(), "original sheet must load")
	assert(sheet != null and not sheet.is_empty(), "v2 sheet must load")
	original.convert(Image.FORMAT_RGBA8)
	sheet.convert(Image.FORMAT_RGBA8)
	assert(sheet.get_size() == SHEET_SIZE, "v2 sheet must be 2048x2048")
	for row in range(ROW_COUNT):
		for frame in range(FRAME_COUNT):
			_assert_frame_margin(sheet, row, frame)
	_assert_original_row_preserved(sheet, original, 0, 1, MOVE_OFFSET, 500)
	_assert_original_row_preserved(sheet, original, 1, 2, ATTACK_OFFSET, 440)
	_assert_attack_overflow_reassigned(sheet)
	var suspicious_white_pixels := (
		_count_suspicious_white_pixels(sheet, 0)
		+ _count_suspicious_white_pixels(sheet, 3)
	)
	assert(
		suspicious_white_pixels == 0,
		"generated rows must not contain white checker remnants: %d" % suspicious_white_pixels
	)
	print(
		"THORNBACK_CRAWLER_V2_SHEET_TEST_OK "
		+ "frames=16 minimum_margin=32 white_pixels=0"
	)
	quit()




func _assert_attack_overflow_reassigned(sheet: Image) -> void:
	const ATTACK_ROW := 2
	const SOURCE_FRAME_INDEX := 1
	const TARGET_FRAME_INDEX := 2
	const SOURCE_NOISE_REGION := Rect2i(416, 0, 64, 512)
	const TARGET_OVERFLOW_REGION := Rect2i(32, 0, 32, 512)
	var source_origin := Vector2i(
		SOURCE_FRAME_INDEX * FRAME_SIZE.x,
		ATTACK_ROW * FRAME_SIZE.y
	)
	for y in range(
		SOURCE_NOISE_REGION.position.y,
		SOURCE_NOISE_REGION.end.y
	):
		for x in range(
			SOURCE_NOISE_REGION.position.x,
			SOURCE_NOISE_REGION.end.x
		):
			assert(
				sheet.get_pixelv(source_origin + Vector2i(x, y)).a <= 0.01,
				"attack frame two right overflow region must be transparent"
			)
	var target_origin := Vector2i(
		TARGET_FRAME_INDEX * FRAME_SIZE.x,
		ATTACK_ROW * FRAME_SIZE.y
	)
	var restored_pixel_count := 0
	for y in range(
		TARGET_OVERFLOW_REGION.position.y,
		TARGET_OVERFLOW_REGION.end.y
	):
		for x in range(
			TARGET_OVERFLOW_REGION.position.x,
			TARGET_OVERFLOW_REGION.end.x
		):
			if sheet.get_pixelv(target_origin + Vector2i(x, y)).a > 0.01:
				restored_pixel_count += 1
	assert(
		restored_pixel_count > 0,
		"attack frame three left overflow pixels must be restored"
	)


func _count_suspicious_white_pixels(sheet: Image, row: int) -> int:
	var count := 0
	var start_y := row * FRAME_SIZE.y
	var end_y := start_y + FRAME_SIZE.y
	for y in range(start_y, end_y):
		for x in range(sheet.get_width()):
			var color := sheet.get_pixel(x, y)
			if color.a <= 0.01:
				continue
			var minimum := minf(color.r, minf(color.g, color.b))
			var maximum := maxf(color.r, maxf(color.g, color.b))
			if minimum >= 0.80 and maximum - minimum <= 0.08:
				count += 1
	return count


func _assert_frame_margin(sheet: Image, row: int, frame: int) -> void:
	var frame_origin := Vector2i(frame * FRAME_SIZE.x, row * FRAME_SIZE.y)
	var minimum := FRAME_SIZE
	var maximum := Vector2i(-1, -1)
	for y in range(FRAME_SIZE.y):
		for x in range(FRAME_SIZE.x):
			if sheet.get_pixelv(frame_origin + Vector2i(x, y)).a <= 0.01:
				continue
			minimum.x = mini(minimum.x, x)
			minimum.y = mini(minimum.y, y)
			maximum.x = maxi(maximum.x, x)
			maximum.y = maxi(maximum.y, y)
	assert(maximum.x >= minimum.x, "frame must contain visible pixels")
	var margins := Vector4i(
		minimum.x,
		minimum.y,
		FRAME_SIZE.x - maximum.x - 1,
		FRAME_SIZE.y - maximum.y - 1
	)
	assert(
		mini(mini(margins.x, margins.y), mini(margins.z, margins.w)) \
			>= MINIMUM_MARGIN,
		"frame margin must be at least 32px: row=%d frame=%d margins=%s"
			% [row, frame, margins]
	)


func _assert_original_row_preserved(
	sheet: Image,
	original: Image,
	source_row: int,
	target_row: int,
	offset: Vector2i,
	copy_height: int
) -> void:
	for frame in range(FRAME_COUNT):
		if source_row == 1 and frame == 1:
			continue
		var original_region := original.get_region(Rect2i(
			Vector2i(frame * ORIGINAL_FRAME_SIZE.x, source_row * ORIGINAL_FRAME_SIZE.y),
			Vector2i(ORIGINAL_FRAME_SIZE.x, copy_height)
		))
		var v2_region := sheet.get_region(Rect2i(
			Vector2i(
				frame * FRAME_SIZE.x + offset.x,
				target_row * FRAME_SIZE.y + offset.y
			),
			Vector2i(ORIGINAL_FRAME_SIZE.x, copy_height)
		))
		assert(
			original_region.get_data() == v2_region.get_data(),
			"original animation pixels changed: source_row=%d frame=%d"
				% [source_row, frame]
		)








