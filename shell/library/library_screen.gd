class_name LibraryScreen
extends Screen
## SC-02: choose a game (docs/design/screens.md#sc-02-library).

signal play_requested(game_id: StringName)
signal settings_requested
signal leave_requested

const APP_TITLE := "Faxavi Retro Experience"
const ICON_WIDTH := ShellLayout.ICON_WIDTH

var _games: Array[GameDefinition] = []
var _records: Records
var _last_played: StringName
var _entries: Array[LibraryEntry] = []
var _configured := false


func setup(games: Array[GameDefinition], records: Records, last_played: StringName) -> void:
	_games = games
	_records = records
	_last_played = last_played
	_configured = true


func _ready() -> void:
	assert(_configured, "LibraryScreen needs setup() before add_child")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_bar())
	if _games.is_empty():
		var message := Label.new()
		message.name = "EmptyMessage"
		message.text = "MSG_LIBRARY_EMPTY"
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		message.offset_left = ShellLayout.SIDE
		message.offset_right = -ShellLayout.SIDE
		message.offset_top = ShellLayout.TOP_BAR_HEIGHT
		add_child(message)
	else:
		var items := ShellLayout.scrolling_list(self)
		for definition in _games:
			var entry := LibraryEntry.new()
			entry.name = "Entry_%s" % definition.id
			entry.setup(definition, _records.best(definition.id), definition.id == _last_played)
			entry.pressed.connect(_on_entry_pressed.bind(definition.id))
			items.add_child(entry)
			_entries.append(entry)
	_records.changed.connect(_on_records_changed)
	super()
	_scroll_to_last_played.call_deferred()


## Leaving keeps the library as it is (N18), so input stays on.
func handle_back() -> void:
	leave_requested.emit()


func entries() -> Array[LibraryEntry]:
	return _entries.duplicate()


func _top_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "TopBar"
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = ShellLayout.TOP_BAR_HEIGHT
	bar.offset_left = ShellLayout.SIDE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.name = "Title"
	title.text = APP_TITLE
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.theme_type_variation = &"ValueLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(title)
	var settings := Button.new()
	settings.name = "SettingsButton"
	settings.custom_minimum_size = Vector2(ShellLayout.TOP_BAR_HEIGHT, ShellLayout.TOP_BAR_HEIGHT)
	settings.focus_mode = Control.FOCUS_NONE
	settings.theme_type_variation = &"SymbolButton"
	settings.add_theme_constant_override(&"icon_max_width", ICON_WIDTH)
	settings.icon = load("res://shared/icons/settings.png")
	settings.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings.pressed.connect(_on_settings_pressed)
	bar.add_child(settings)
	return bar


func _scroll_to_last_played() -> void:
	for entry in _entries:
		if entry.is_highlighted() and is_inside_tree():
			(get_node(^"List") as ScrollContainer).ensure_control_visible(entry)


func _on_entry_pressed(game_id: StringName) -> void:
	if not accepts_input:
		return
	play_requested.emit(game_id)
	_stop_input()


func _on_settings_pressed() -> void:
	settings_requested.emit()
	_stop_input()


func _on_records_changed() -> void:
	for entry in _entries:
		entry.show_best(_records.best(entry.definition.id))
