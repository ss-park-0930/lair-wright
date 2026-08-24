class_name DungeonExcavationRenderLayers
extends RefCounted

var _rear_texture: Texture2D
var _floor_texture: Texture2D
var _front_texture: Texture2D


func _init(
	rear_texture: Texture2D = null,
	floor_texture: Texture2D = null,
	front_texture: Texture2D = null
) -> void:
	_rear_texture = rear_texture
	_floor_texture = floor_texture
	_front_texture = front_texture


func get_rear_texture() -> Texture2D:
	return _rear_texture


func get_floor_texture() -> Texture2D:
	return _floor_texture


func get_front_texture() -> Texture2D:
	return _front_texture


func is_valid() -> bool:
	return _rear_texture != null and _floor_texture != null and _front_texture != null
