class_name MapBattlePreviewWindow
extends Window

var _preview_canvas: MapBattlePreviewCanvas


func _ready() -> void:
	title = tr(&"DEV_MAP_EDITOR_BATTLE_PREVIEW_TITLE")
	min_size = Vector2i(760, 480)
	transient = true
	close_requested.connect(hide)
	_preview_canvas = MapBattlePreviewCanvas.new()
	_preview_canvas.name = "MapBattlePreviewCanvas"
	_preview_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_preview_canvas)
	# Child Window nodes may become visible when they enter the tree. The preview
	# is an explicit editor action and must never open with the editor itself.
	hide()


func show_preview(
	document: DungeonMapGraphDocument,
	theme: DungeonVisualThemeDefinition,
	path_piece_catalog: PathPieceCatalog
) -> void:
	_preview_canvas.show_loading()
	popup_centered(Vector2i(1440, 840))
	_preview_canvas.configure.call_deferred(document, theme, path_piece_catalog)


func get_preview_canvas() -> MapBattlePreviewCanvas:
	return _preview_canvas
