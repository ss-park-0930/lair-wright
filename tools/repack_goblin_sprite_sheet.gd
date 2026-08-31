extends SceneTree

const SHEET_PATH := "res://assets/battle/units/goblin_guard/goblin_guard_full_sheet.png"
const FRAME_WIDTH := 384
const ROW_COUNT := 3
const SAFE_ATTACK_FRAME := 1
const REPLACED_ATTACK_FRAME := 2
const RECOVERY_FRAME := 3
const RECOVERY_LEFT_CLEANUP := 12


func _initialize() -> void:
	_repack.call_deferred()


func _repack() -> void:
	var path := ProjectSettings.globalize_path(SHEET_PATH)
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		push_error("processed goblin sprite sheet could not be loaded")
		quit(1)
		return
	image.convert(Image.FORMAT_RGBA8)
	var attack_y := int(round(float(image.get_height()) * 2.0 / ROW_COUNT))
	var attack_height := image.get_height() - attack_y
	var safe_attack := image.get_region(Rect2i(
		SAFE_ATTACK_FRAME * FRAME_WIDTH,
		attack_y,
		FRAME_WIDTH,
		attack_height
	))
	image.fill_rect(
		Rect2i(
			REPLACED_ATTACK_FRAME * FRAME_WIDTH,
			attack_y,
			FRAME_WIDTH,
			attack_height
		),
		Color.TRANSPARENT
	)
	image.blit_rect(
		safe_attack,
		Rect2i(Vector2i.ZERO, safe_attack.get_size()),
		Vector2i(REPLACED_ATTACK_FRAME * FRAME_WIDTH, attack_y)
	)
	image.fill_rect(
		Rect2i(
			RECOVERY_FRAME * FRAME_WIDTH,
			attack_y,
			RECOVERY_LEFT_CLEANUP,
			attack_height
		),
		Color.TRANSPARENT
	)
	var error := image.save_png(path)
	if error != OK:
		push_error("repacked goblin sprite sheet could not be saved: %s" % error_string(error))
		quit(1)
		return
	print("GOBLIN_SPRITE_SHEET_REPACKED")
	quit()
