class_name MapBattlePreviewTerrainSurface
extends ColorRect


func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1
	z_as_relative = true


func configure(render_result: DungeonQuarterViewGpuRenderResult) -> void:
	if render_result == null or not render_result.is_valid():
		material = null
		hide()
		return
	material = render_result.get_material()
	show()
