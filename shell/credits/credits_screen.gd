class_name CreditsScreen
extends Screen
## SC-10: app version, authorship and licences, one section in each frame
## (docs/product/store-and-ip.md#credits-and-licences).

signal closed

const CREDITS_FILE := "res://shell/credits/credits.txt"
const PUBLISHER := "Faxavi Games"

var _sections: Array[String] = []
var _items: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ShellLayout.top_bar(&"UI_CREDITS", "res://shared/icons/close.png", _on_close))
	_items = ShellLayout.scrolling_list(self)
	_sections = sections()
	_add_section()
	super()


func handle_back() -> void:
	_on_close()


## The texts of the sections, in the order of the specification.
static func sections() -> Array[String]:
	var result: Array[String] = []
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	var title := str(ProjectSettings.get_setting("application/config/name", ""))
	result.append("%s %s\n%s" % [title, version, PUBLISHER])
	result.append(TranslationServer.translate(&"UI_CREDITS_MADE_BY"))
	var credits := FileAccess.get_file_as_string(CREDITS_FILE)
	result.append(
		TranslationServer.translate(&"UI_CREDITS_OTHERS") + "\n\n" + credits.strip_edges()
	)
	result.append(Engine.get_license_text().strip_edges())
	for component: Dictionary in Engine.get_copyright_info():
		var lines := PackedStringArray([str(component["name"])])
		for part: Dictionary in component["parts"]:
			for owner_line: String in part["copyright"]:
				lines.append("© " + owner_line)
			lines.append(str(part["license"]))
		result.append("\n".join(lines))
	var licenses := Engine.get_license_info()
	var texts := PackedStringArray()
	for license_name: String in licenses:
		texts.append("== %s\n%s" % [license_name, str(licenses[license_name]).strip_edges()])
	result.append("\n\n".join(texts))
	return result


func _process(_delta: float) -> void:
	_add_section()


func _add_section() -> void:
	if _sections.is_empty():
		set_process(false)
		return
	var label := Label.new()
	label.name = "Section%d" % _items.get_child_count()
	label.text = _sections.pop_front()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(600, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items.add_child(label)


func _on_close() -> void:
	closed.emit()
	_stop_input()
