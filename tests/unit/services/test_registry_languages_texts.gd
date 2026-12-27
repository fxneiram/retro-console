extends GutTest
## TC-LIB-01, TC-LIB-05, TC-LOC-01, TC-LOC-05, TC-RUL-07 and the choice of language.

const LIBRARY_ORDER: Array[StringName] = [
	&"reflex_grid",
	&"memory_grid",
	&"pixel_runner",
	&"number_merge",
	&"neon_dodge",
	&"kite_gates",
	&"fuel_lane",
	&"double_slide",
]
const SCENE := "res://tests/checks/fixtures/scene_fixture.tscn"
const TEXTS := "res://texts/texts.csv"
const MAX_MESSAGE_LENGTH := 120
const KEY_PATTERN := "^(UI|MSG)_[A-Z0-9_]+$"

var _dir: String


func before_each() -> void:
	_dir = TestSupport.new_directory()


func _definition(id: StringName) -> GameDefinition:
	var definition := GameDefinition.new()
	definition.id = id
	definition.title = "Game"
	definition.genre_key = &"G_GENRE"
	definition.goal_key = &"G_GOAL"
	definition.controls_key = &"G_CONTROLS"
	var icon := PlaceholderTexture2D.new()
	icon.size = Vector2(480, 480)
	definition.icon = icon
	definition.scene_path = SCENE
	definition.sound_cues = [&"hit", &"miss"]
	return definition


func _save(definition: Resource, file_name: String) -> String:
	var path := _dir.path_join(file_name + ".tres")
	assert_eq(ResourceSaver.save(definition, path), OK)
	return path


# TC-LIB-01, for the games that exist so far: valid, in library order, none rejected.
# The list grows with each game until all five are in it (#57).
func test_real_game_list() -> void:
	var registry := GameRegistry.new()
	registry.load_definitions(GameList.DEFINITION_PATHS)
	assert_eq(registry.rejected().size(), 0)
	assert_eq(registry.all().size(), GameList.DEFINITION_PATHS.size())
	var ids: Array[StringName] = []
	for definition in registry.all():
		ids.append(definition.id)
	assert_eq(ids, LIBRARY_ORDER.slice(0, ids.size()), "library order")


# TC-LIB-05
func test_each_fault_rejects_only_its_entry() -> void:
	var faults := {
		"null icon": func(d: GameDefinition) -> void: d.icon = null,
		"small icon":
		func(d: GameDefinition) -> void:
			var small := PlaceholderTexture2D.new()
			small.size = Vector2(64, 64)
			d.icon = small,
		"missing scene": func(d: GameDefinition) -> void: d.scene_path = "res://none/none.tscn",
		"scene not tscn": func(d: GameDefinition) -> void: d.scene_path = "res://x/definition.tres",
		"bad id": func(d: GameDefinition) -> void: d.id = &"Bad Id",
		"empty title": func(d: GameDefinition) -> void: d.title = "",
		"long title": func(d: GameDefinition) -> void: d.title = "Fourteen chars",
		"empty genre": func(d: GameDefinition) -> void: d.genre_key = &"",
		"empty goal": func(d: GameDefinition) -> void: d.goal_key = &"",
		"empty controls": func(d: GameDefinition) -> void: d.controls_key = &"",
		"duplicated cue": func(d: GameDefinition) -> void: d.sound_cues = [&"hit", &"hit"],
		"bad cue": func(d: GameDefinition) -> void: d.sound_cues = [&"Hit"],
	}
	var paths: Array[String] = [_save(_definition(&"first"), "first")]
	var index := 0
	for fault: String in faults:
		var definition := _definition(StringName("bad_%d" % index))
		faults[fault].call(definition)
		paths.append(_save(definition, "bad_%d" % index))
		index += 1
	paths.append(_dir.path_join("missing.tres"))
	paths.append(_save(_definition(&"first"), "duplicate"))
	paths.append(_save(PlaceholderTexture2D.new(), "not_a_definition"))
	paths.append(_save(_definition(&"last"), "last"))
	var registry := GameRegistry.new()
	registry.load_definitions(paths)
	var ids: Array[StringName] = []
	for definition in registry.all():
		ids.append(definition.id)
	assert_eq(ids, [&"first", &"last"] as Array[StringName], "the others remain, in order")
	assert_eq(registry.rejected().size(), faults.size() + 3, "one rejection for each fault")
	for error in registry.rejected():
		assert_eq(error.code, GameRegistry.CODE)
		assert_string_contains(error.message, _dir)
	assert_eq(registry.find(&"last").title, "Game")
	assert_null(registry.find(&"bad_0"))


func test_seventeen_cues_are_too_many() -> void:
	var definition := _definition(&"many")
	var cues: Array[StringName] = []
	for i in 17:
		cues.append(StringName("cue_%d" % i))
	definition.sound_cues = cues
	var registry := GameRegistry.new()
	registry.load_definitions([_save(definition, "many")])
	assert_eq(registry.all().size(), 0)
	assert_string_contains(registry.rejected()[0].message, "sound_cues")


func _texts() -> Array[PackedStringArray]:
	var file := FileAccess.open(TEXTS, FileAccess.READ)
	var rows: Array[PackedStringArray] = []
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() > 1 or (row.size() == 1 and not row[0].is_empty()):
			rows.append(row)
	return rows


# TC-LOC-01, without the font, which arrives with the visual system (#46).
func test_texts_are_complete_and_used_keys_exist() -> void:
	var rows := _texts()
	var header := rows[0]
	assert_eq(header[0], "keys")
	for language in Languages.ACTIVE:
		assert_true(header.has(String(language)), "column for %s" % language)
	var keys: Dictionary[String, bool] = {}
	for i in range(1, rows.size()):
		var row := rows[i]
		assert_false(keys.has(row[0]), "duplicate key %s" % row[0])
		keys[row[0]] = true
		for language in Languages.ACTIVE:
			var column := header.find(String(language))
			assert_true(
				row.size() > column and not row[column].is_empty(), "%s in %s" % [row[0], language]
			)
	var used := _keys_used_in_project()
	for key: String in used:
		assert_true(keys.has(key), "key %s used in %s exists" % [key, used[key]])


func _keys_used_in_project() -> Dictionary[String, String]:
	var pattern := RegEx.create_from_string('[&]?"((?:UI|MSG)_[A-Z0-9_]+)"')
	var used: Dictionary[String, String] = {}
	for path in _project_files("res://"):
		var text := FileAccess.get_file_as_string(path)
		for found in pattern.search_all(text):
			used[found.get_string(1)] = path
	return used


func _project_files(directory: String) -> Array[String]:
	var files: Array[String] = []
	for entry in DirAccess.get_directories_at(directory):
		if entry.begins_with(".") or entry in ["addons", "tests", "docs", "ci", "build"]:
			continue
		files.append_array(_project_files(directory.path_join(entry)))
	for entry in DirAccess.get_files_at(directory):
		if entry.get_extension() in ["gd", "tscn", "tres"]:
			files.append(directory.path_join(entry))
	return files


# TC-LOC-05, for the dialog messages. Game texts are measured by each game's tests.
func test_message_lengths() -> void:
	var rows := _texts()
	var header := rows[0]
	for i in range(1, rows.size()):
		if not rows[i][0].begins_with("MSG_"):
			continue
		for language in Languages.ACTIVE:
			var text := rows[i][header.find(String(language))]
			assert_lte(text.length(), MAX_MESSAGE_LENGTH, rows[i][0])


func test_spanish_translation_is_loaded() -> void:
	var previous := TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	assert_eq(tr(&"UI_LOADING"), "Cargando")
	assert_eq(tr(&"UI_LANG_ES"), "Español")
	TranslationServer.set_locale(previous)


func test_language_choice() -> void:
	var one: Array[StringName] = [&"es"]
	var two: Array[StringName] = [&"es", &"en"]
	assert_eq(Languages.resolve("es_MX", &"auto", one), &"es")
	assert_eq(Languages.resolve("en_US", &"auto", one), &"es", "no match: the first")
	assert_eq(Languages.resolve("", &"auto", one), &"es")
	assert_eq(Languages.resolve("en_US", &"auto", two), &"en")
	assert_eq(Languages.resolve("en_US", &"es", two), &"es", "a choice wins")
	assert_eq(Languages.resolve("es-CO", &"fr", two), &"es", "an inactive choice is ignored")
	assert_eq(Languages.ACTIVE, one)


# TC-RUL-07
func test_seed_source() -> void:
	var source := SeedSource.new()
	var previous := -1
	for i in 1000:
		var value := source.next_seed()
		assert_between(value, 0, 4_294_967_295)
		assert_ne(value, previous)
		previous = value


func test_fake_seed_source_repeats_the_last() -> void:
	var fake := FakeSeedSource.new([7, 9])
	assert_eq([fake.next_seed(), fake.next_seed(), fake.next_seed()], [7, 9, 9])
