extends SceneTree

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("run_tests")


func run_tests() -> void:
	_test_translation_catalog()
	_test_gameplay_code_has_no_korean_literals()

	if _failures.is_empty():
		print("I18N_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_translation_catalog() -> void:
	var catalog := FileAccess.open("res://localization/game.csv", FileAccess.READ)
	if catalog == null:
		_failures.append("translation catalog could not be opened")
		return
	var header := catalog.get_csv_line()
	if header.size() != 3 or header[0] != "keys" or header[1] != "en" or header[2] != "ko":
		_failures.append("translation catalog header must be keys,en,ko")
		return

	var seen_keys: Dictionary = {}
	while not catalog.eof_reached():
		var row := catalog.get_csv_line()
		if row.size() == 1 and row[0].is_empty():
			continue
		if row.size() != 3:
			_failures.append("translation row has %d columns" % row.size())
			continue
		var key := StringName(row[0])
		if seen_keys.has(key):
			_failures.append("duplicate translation key: %s" % key)
			continue
		seen_keys[key] = true
		_assert_translation(key, "en", row[1].replace("\\n", "\n"))
		_assert_translation(key, "ko", row[2].replace("\\n", "\n"))
	if seen_keys.is_empty():
		_failures.append("translation catalog is empty")


func _assert_translation(key: StringName, locale: String, expected: String) -> void:
	TranslationServer.set_locale(locale)
	var actual := String(TranslationServer.translate(key))
	if actual != expected:
		_failures.append("%s translation mismatch for %s" % [locale, key])


func _test_gameplay_code_has_no_korean_literals() -> void:
	var korean_pattern := RegEx.new()
	korean_pattern.compile("\"[^\"\\n]*[가-힣]")
	_scan_directory("res://scripts", korean_pattern)
	_scan_directory("res://features", korean_pattern)


func _scan_directory(path: String, korean_pattern: RegEx) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		_failures.append("could not scan directory: %s" % path)
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		var entry_path := path.path_join(entry)
		if directory.current_is_dir():
			_scan_directory(entry_path, korean_pattern)
		elif entry.get_extension() == "gd":
			var source := FileAccess.get_file_as_string(entry_path)
			if korean_pattern.search(source) != null:
				_failures.append("hard-coded Korean text found in %s" % entry_path)
		entry = directory.get_next()
	directory.list_dir_end()
