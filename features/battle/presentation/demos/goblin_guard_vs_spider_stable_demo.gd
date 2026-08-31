class_name GoblinGuardVsSpiderStableDemo
extends GoblinGuardVsSpiderDemo


func _ready() -> void:
	_simulation.unit_damaged.connect(_on_unit_damaged)
	_setup_encounter()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	queue_redraw()


func _on_viewport_size_changed() -> void:
	# Window resizing is presentation-only and must not cancel an active attack.
	queue_redraw()
