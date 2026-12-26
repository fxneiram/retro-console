class_name LibraryEntry
extends Button
## One game in SC-02; the whole entry is the target. It holds no logic
## (docs/design/screens.md#sc-02-library).

const SIZE := Vector2(672, 168)
const ICON := Vector2(120, 120)

var definition: GameDefinition
var _best := Records.NO_RECORD
var _highlighted := false
var _best_value: Label
var _best_label: Label
var _no_record: Label


func setup(p_definition: GameDefinition, best_score: int, highlighted: bool) -> void:
	definition = p_definition
	_best = best_score
	_highlighted = highlighted


func _ready() -> void:
	assert(definition != null, "LibraryEntry needs setup() before add_child")
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS
	theme_type_variation = &"LastPlayedEntry" if _highlighted else &"LibraryEntry"
	var row := HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: Side in [SIDE_LEFT, SIDE_TOP]:
		row.set_offset(side, 16)
	for side: Side in [SIDE_RIGHT, SIDE_BOTTOM]:
		row.set_offset(side, -16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 16)
	add_child(row)
	var game_icon := TextureRect.new()
	game_icon.name = "Icon"
	game_icon.texture = definition.icon
	game_icon.custom_minimum_size = ICON
	game_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	game_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	game_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(game_icon)
	var names := _column(row, "Names", 320)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _label(names, "Title", definition.title)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.theme_type_variation = &"ValueLabel"
	var genre := _label(names, "Genre", definition.genre_key)
	genre.theme_type_variation = &"DimLabel"
	var record := _column(row, "Record", 176)
	_best_label = _label(record, "BestLabel", "UI_BEST")
	_best_label.theme_type_variation = &"DimLabel"
	_best_value = _label(record, "BestValue", "")
	_best_value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_best_value.theme_type_variation = &"ValueLabel"
	_no_record = _label(record, "NoRecord", "UI_NO_RECORD_YET")
	_no_record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _highlighted:
		var mark := TextureRect.new()
		mark.name = "LastPlayedMark"
		mark.texture = load("res://shared/icons/last_played.png")
		mark.custom_minimum_size = Vector2(40, 40)
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(mark)
	show_best(_best)


func is_highlighted() -> bool:
	return _highlighted


## Shows a record, or "No record yet" for Records.NO_RECORD.
func show_best(best_score: int) -> void:
	_best = best_score
	var has_record := best_score != Records.NO_RECORD
	_best_label.visible = has_record
	_best_value.visible = has_record
	_best_value.text = str(best_score) if has_record else ""
	_no_record.visible = not has_record


func _column(parent: Control, node_name: String, width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = node_name
	column.custom_minimum_size = Vector2(width, 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(column)
	return column


func _label(parent: Control, node_name: String, text_value: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
