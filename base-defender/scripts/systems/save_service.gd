extends RefCounted


static func load_config_value(
		path: String,
		section: String,
		key: String,
		default_value: Variant
) -> Variant:
	var config := ConfigFile.new()

	if config.load(path) != OK:
		return default_value

	return config.get_value(section, key, default_value)


static func save_config_value(
		path: String,
		section: String,
		key: String,
		value: Variant
) -> void:
	var config := ConfigFile.new()
	config.set_value(section, key, value)
	config.save(path)


static func load_integer_list(path: String, max_entries: int) -> Array:
	var values: Array = []

	if not FileAccess.file_exists(path):
		return values

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return values

	while not file.eof_reached():
		var line := file.get_line().strip_edges()

		if line.is_valid_int():
			values.append(line.to_int())

	values.sort()
	values.reverse()

	if values.size() > max_entries:
		values.resize(max_entries)

	return values


static func save_integer_list(path: String, values: Array) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)

	if file == null:
		return

	for value in values:
		file.store_line(str(value))
