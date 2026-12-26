class_name ContractGames
extends RefCounted
## The games that the contract suite and the replay runner receive: every line of
## GameList, then the fake contract games. A game's driver and replays are in
## tests/games/<id>/; those of a fake lie next to its definition.

const FAKES: Array[String] = [
	"res://tests/fakes/fake_contract_game/definition.tres",
	"res://tests/fakes/fake_press_game/definition.tres",
]
const FAKES_ROOT := "res://tests/fakes/"


## Definition paths, as parameters of the tests.
static func paths() -> Array[String]:
	var all: Array[String] = GameList.DEFINITION_PATHS.duplicate()
	all.append_array(FAKES)
	return all


static func definition(path: String) -> GameDefinition:
	return load(path) as GameDefinition


## The folder of the game's own tests, with a trailing slash.
static func test_folder(path: String) -> String:
	if path.begins_with(FAKES_ROOT):
		return path.get_base_dir() + "/"
	return "res://tests/games/%s/" % definition(path).id


## A new driver; every run needs its own, because a driver may keep state.
static func driver(path: String) -> GameDriver:
	var script := load(test_folder(path) + "driver.gd") as GDScript
	return script.new() as GameDriver


## The rules script: games/<id>/<id>_rules.gd unless the driver names another.
static func rules_script(path: String) -> GDScript:
	var named := driver(path).rules_path
	if named.is_empty():
		var game := definition(path)
		named = game.scene_path.get_base_dir().path_join("%s_rules.gd" % game.id)
	return load(named) as GDScript


## The entries of replays.json, or an empty list if the file is missing.
static func replays(path: String) -> Array:
	var file := test_folder(path) + "replays.json"
	if not FileAccess.file_exists(file):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	return parsed if parsed is Array else []
