extends SceneTree

const OUTPUT_DIRECTORY := "res://content/dungeon/maps/candidates"


func _init() -> void:
	var error := DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(OUTPUT_DIRECTORY)
	)
	if error != OK:
		push_error("Could not create designed-map output directory: %s" % error)
		quit(1)
		return
	var output_names := PackedStringArray([
		"folded_front.tres",
		"twin_galleries.tres",
		"spiral_bulwark.tres",
	])
	var catalog := PrototypePathPieceCatalog.new()
	var factory := DesignedDungeonMapCandidateFactory.new(catalog)
	var builder := DungeonMapGraphBuilder.new(catalog)
	var documents := factory.create_all()
	for index in range(documents.size()):
		var document := documents[index]
		builder.rebuild_edges(document)
		var validation := builder.validate(document)
		if not validation.is_valid():
			push_error(
				"Designed map %s is invalid: %s" % [
					document.map_id,
					validation.get_errors(),
				]
			)
			quit(1)
			return
		var output_path := "%s/%s" % [OUTPUT_DIRECTORY, output_names[index]]
		error = ResourceSaver.save(document, output_path)
		if error != OK:
			push_error("Could not save designed map %s: %s" % [output_path, error])
			quit(1)
			return
		print("DESIGNED_MAP_SAVED id=%s path=%s" % [document.map_id, output_path])
	quit(0)
