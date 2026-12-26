class_name ForbiddenNames
extends RefCounted
## CT-18: searches a game's source files for what a game may not use
## (docs/architecture/contracts.md#what-a-game-may-use): the classes of the console,
## lookups above its root, clocks and timers of the tree, global randomness,
## threads, files and network, input outside _gui_input, audio, physics, and
## settings owned by the session. Comments are not searched.

## Folders whose classes a game may not name.
const CONSOLE_FOLDERS: Array[String] = [
	"res://app", "res://shell", "res://session", "res://services", "res://ui"
]
const PATTERNS: Array[String] = [
	# Lookups above its own root, and the tree's clocks, timers and pause.
	"\\bget_tree\\s*\\(",
	"\\bget_parent\\s*\\(",
	"\\bget_viewport\\s*\\(",
	"\\bget_window\\s*\\(",
	"[\"']/root",
	"\\bSceneTree\\b",
	"\\bcreate_timer\\b",
	"\\bpaused\\b",
	"\\bprocess_mode\\b",
	# The interpolation fraction is allowed for drawing between steps (common rules).
	"\\bEngine\\s*\\.(?!get_physics_interpolation_fraction\\b)",
	"\\bProjectSettings\\b",
	"\\bDisplayServer\\b",
	"\\bTime\\s*\\.",
	"\\bOS\\s*\\.",
	# Randomness that is not one seeded generator.
	"(?<![\\w.])(randi|randf|randfn|randi_range|randf_range|randomize|seed)\\s*\\(",
	"\\.shuffle\\s*\\(",
	"\\.pick_random\\s*\\(",
	# Threads, files and network.
	"\\b(Thread|Mutex|Semaphore|WorkerThreadPool)\\b",
	"\\b(FileAccess|DirAccess|ResourceLoader|ResourceSaver|ConfigFile)\\b",
	"user://",
	"\\b(HTTPRequest|HTTPClient|StreamPeer\\w*|PacketPeer\\w*|TCPServer|UDPServer)\\b",
	"\\b(WebSocketPeer|WebRTC\\w*|ENet\\w*|MultiplayerPeer|JavaScriptBridge)\\b",
	"(?<![\\w.])load\\s*\\(",
	'\\bpreload\\s*\\(\\s*"[^"]*(?<!\\.gd)"',
	# Input other than _gui_input.
	"\\bfunc\\s+_(input|unhandled_input|unhandled_key_input|shortcut_input)\\b",
	"\\bInput\\s*\\.",
	"\\bInputMap\\b",
	# Audio and physics.
	"\\b(AudioStreamPlayer\\w*|AudioServer)\\b",
	"\\b(RigidBody|CharacterBody|StaticBody|AnimatableBody|PhysicsBody)[23]D\\b",
	"\\b(Area|CollisionShape|CollisionPolygon|RayCast|ShapeCast)[23]D\\b",
	"\\bPhysics(Server|DirectSpaceState)[23]D\\b",
]


## Every forbidden name in the source files of the game of [param definition_path],
## as "file:line: name". The driver and replays of a fake are not game source.
static func search(definition_path: String) -> Array[String]:
	var definition := load(definition_path) as GameDefinition
	var folder := definition.scene_path.get_base_dir()
	var expressions: Array[RegEx] = []
	for pattern in PATTERNS + _console_classes():
		expressions.append(RegEx.create_from_string(pattern))
	var found: Array[String] = []
	for file in _files(folder):
		var number := 0
		for line in FileAccess.get_file_as_string(file).split("\n"):
			number += 1
			var code := _without_comment(line) if file.ends_with(".gd") else line
			for expression in expressions:
				var hit := expression.search(code)
				if hit != null:
					found.append("%s:%d: %s" % [file, number, hit.get_string()])
	return found


static func _console_classes() -> Array[String]:
	var names: Array[String] = []
	var declaration := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	for folder in CONSOLE_FOLDERS:
		for file in _files(folder):
			if not file.ends_with(".gd"):
				continue
			var hit := declaration.search(FileAccess.get_file_as_string(file))
			if hit != null:
				names.append("\\b%s\\b" % hit.get_string(1))
	return names


## Scripts, scenes and resources under [param folder], except a fake's driver.
static func _files(folder: String) -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn", "tres"] and file != "driver.gd":
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder.path_join(sub)))
	return found


## The line before a # that is outside a string.
static func _without_comment(line: String) -> String:
	var quote := ""
	for i in line.length():
		var character := line[i]
		if quote.is_empty():
			if character == "#":
				return line.left(i)
			if character == '"' or character == "'":
				quote = character
		elif character == quote and (i == 0 or line[i - 1] != "\\"):
			quote = ""
	return line
