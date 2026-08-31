extends SceneTree

const SOURCE_PATH := "res://.godot/goblin_guard_full_sheet_source.png"
const OUTPUT_PATH := "res://assets/battle/units/goblin_guard/goblin_guard_full_sheet.png"
const BACKGROUND_MINIMUM := 210.0 / 255.0
const BACKGROUND_CHROMA := 12.0 / 255.0
const TRANSPARENT_MINIMUM := 244.0 / 255.0

var _image: Image
var _width := 0
var _height := 0
var _outside := PackedByteArray()
var _queue := PackedInt32Array()


func _initialize() -> void:
	_process_sheet.call_deferred()


func _process_sheet() -> void:
	_image = Image.load_from_file(ProjectSettings.globalize_path(SOURCE_PATH))
	if _image == null or _image.is_empty():
		push_error("goblin sprite source image could not be loaded")
		quit(1)
		return
	_image.convert(Image.FORMAT_RGBA8)
	_width = _image.get_width()
	_height = _image.get_height()
	_outside.resize(_width * _height)
	for x in range(_width):
		_try_enqueue(x, 0)
		_try_enqueue(x, _height - 1)
	for y in range(_height):
		_try_enqueue(0, y)
		_try_enqueue(_width - 1, y)
	var queue_head := 0
	while queue_head < _queue.size():
		var index := _queue[queue_head]
		queue_head += 1
		var x := index % _width
		var y := index / _width
		_try_enqueue(x - 1, y)
		_try_enqueue(x + 1, y)
		_try_enqueue(x, y - 1)
		_try_enqueue(x, y + 1)
	_apply_alpha()
	var error := _image.save_png(ProjectSettings.globalize_path(OUTPUT_PATH))
	if error != OK:
		push_error("goblin sprite sheet could not be saved: %s" % error_string(error))
		quit(1)
		return
	print("GOBLIN_SPRITE_SHEET_PROCESSED")
	quit()


func _try_enqueue(x: int, y: int) -> void:
	if x < 0 or y < 0 or x >= _width or y >= _height:
		return
	var index := y * _width + x
	if _outside[index] != 0:
		return
	var color := _image.get_pixel(x, y)
	var minimum := minf(color.r, minf(color.g, color.b))
	var maximum := maxf(color.r, maxf(color.g, color.b))
	if minimum < BACKGROUND_MINIMUM or maximum - minimum > BACKGROUND_CHROMA:
		return
	_outside[index] = 1
	_queue.append(index)


func _apply_alpha() -> void:
	for y in range(_height):
		for x in range(_width):
			var index := y * _width + x
			var color := _image.get_pixel(x, y)
			if _outside[index] == 0:
				color.a = 1.0
			else:
				var minimum := minf(color.r, minf(color.g, color.b))
				color.a = 0.0 if minimum >= TRANSPARENT_MINIMUM else clampf(
					(TRANSPARENT_MINIMUM - minimum)
						/ (TRANSPARENT_MINIMUM - BACKGROUND_MINIMUM),
					0.0,
					1.0
				)
			_image.set_pixel(x, y, color)
