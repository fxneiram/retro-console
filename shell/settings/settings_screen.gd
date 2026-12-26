class_name SettingsScreen
extends Screen
## SC-09: preferences, written to Settings at once (docs/design/screens.md#sc-09-settings).

signal closed
signal credits_requested
signal erase_requested
signal policy_requested
signal privacy_options_requested

const ITEM_SPACING := 16
const BUTTON_HEIGHT := 112.0
## Language names are the keys UI_LANG_<code> (docs/architecture/project-structure.md).
const LANGUAGE_PREFIX := "UI" + "_LANG_"

var _settings: Settings
var _show_privacy := true
var _configured := false


func setup(settings: Settings, show_privacy_options: bool) -> void:
	_settings = settings
	_show_privacy = show_privacy_options
	_configured = true


func _ready() -> void:
	assert(_configured, "SettingsScreen needs setup() before add_child")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ShellLayout.top_bar(&"UI_SETTINGS", "res://shared/icons/close.png", _on_close))
	var items := ShellLayout.scrolling_list(self)
	var levels := PackedStringArray()
	for level in Settings.MAX_LEVEL + 1:
		levels.append(str(level))
	_selector(items, "Music", &"UI_MUSIC", levels, _settings.music_level, &"music_level")
	_selector(
		items,
		"SoundEffects",
		&"UI_SOUND_EFFECTS",
		levels,
		_settings.effects_level,
		&"effects_level"
	)
	_selector(
		items,
		"ScreenEffects",
		&"UI_SCREEN_EFFECTS",
		PackedStringArray(
			[tr(&"UI_EFFECTS_FULL"), tr(&"UI_EFFECTS_REDUCED"), tr(&"UI_EFFECTS_OFF")]
		),
		_settings.screen_effects,
		&"screen_effects"
	)
	var languages := _settings.languages
	if languages.size() >= 2:
		var names := PackedStringArray([tr(&"UI_AUTOMATIC")])
		for language in languages:
			names.append(tr(StringName(LANGUAGE_PREFIX + String(language).to_upper())))
		var current := languages.find(_settings.language) + 1
		_selector(items, "Language", &"UI_LANGUAGE", names, current, &"language")
	if _show_privacy:
		items.add_child(
			_button("PrivacyOptionsButton", &"UI_PRIVACY_OPTIONS", privacy_options_requested)
		)
	items.add_child(_button("PrivacyPolicyButton", &"UI_PRIVACY_POLICY", policy_requested))
	items.add_child(_button("CreditsButton", &"UI_CREDITS", credits_requested))
	var erase := _button("EraseButton", &"UI_ERASE_RECORDS", erase_requested)
	erase.theme_type_variation = &"DestructiveButton"
	items.add_child(erase)
	super()


func handle_back() -> void:
	_on_close()


func _selector(
	items: Control,
	node_name: String,
	label_key: StringName,
	options: PackedStringArray,
	index: int,
	field: StringName
) -> void:
	var selector := SettingSelector.new()
	selector.name = node_name
	selector.setup(label_key, options, index)
	selector.value_changed.connect(_on_value_changed.bind(field))
	items.add_child(selector)


func _on_value_changed(index: int, field: StringName) -> void:
	match field:
		&"music_level":
			_settings.music_level = index
		&"effects_level":
			_settings.effects_level = index
		&"screen_effects":
			_settings.screen_effects = index as Settings.ScreenEffects
		&"language":
			_settings.language = Languages.AUTO if index == 0 else _settings.languages[index - 1]


func _button(node_name: String, key: StringName, signal_to_emit: Signal) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = key
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(
		func() -> void:
			signal_to_emit.emit()
			_stop_input()
	)
	return button


func _on_close() -> void:
	closed.emit()
	_stop_input()
