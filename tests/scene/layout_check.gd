class_name LayoutCheck
extends RefCounted
## The measurements of TC-LAY-01 and TC-LAY-02 (docs/design/screens.md#validation),
## for any screen or dialog placed in a SafeColumn. Returns the problems found.

const MIN_TARGET := 112.0
const MIN_GAP := 16.0
const MIN_TEXT := 32
const EDGE_ZONE := 20.0
const TOLERANCE := 0.5


## Problems of the visible controls under [param root]: outside [param safe] (in
## global units), text inside the edge zone of [param display], text cut or
## smaller than 32 u, targets smaller than 112 u or closer than 16 u.
static func problems(root: Control, safe: Rect2, display: Rect2) -> Array[String]:
	var found: Array[String] = []
	var targets: Array[Control] = []
	var inner := display.grow(-EDGE_ZONE + TOLERANCE)
	for control in _visible_controls(root):
		var rect := control.get_global_rect()
		var path := String(root.get_path_to(control))
		if not safe.grow(TOLERANCE).encloses(rect):
			found.append("%s is outside the safe area: %s" % [path, rect])
		if control is BaseButton:
			targets.append(control)
			if rect.size.x < MIN_TARGET - TOLERANCE or rect.size.y < MIN_TARGET - TOLERANCE:
				found.append("%s is smaller than %d u: %s" % [path, MIN_TARGET, rect.size])
		var text := _text(control)
		if text.is_empty():
			continue
		var font_size := control.get_theme_font_size(&"font_size")
		if font_size < MIN_TEXT:
			found.append("%s has text of %d u" % [path, font_size])
		if control is Label and not inner.encloses(_text_rect(control as Label)):
			found.append("%s has text in the edge zone" % path)
		var needed := control.get_minimum_size()
		if needed.x > rect.size.x + TOLERANCE or needed.y > rect.size.y + TOLERANCE:
			found.append("%s cuts its text: needs %s, has %s" % [path, needed, rect.size])
	for i in targets.size():
		for j in range(i + 1, targets.size()):
			var a := targets[i].get_global_rect().grow(MIN_GAP - TOLERANCE)
			if a.intersects(targets[j].get_global_rect()):
				found.append(
					(
						"%s and %s are closer than %d u"
						% [root.get_path_to(targets[i]), root.get_path_to(targets[j]), MIN_GAP]
					)
				)
	return found


static func _visible_controls(root: Control) -> Array[Control]:
	var result: Array[Control] = []
	for child in root.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			result.append(child)
			result.append_array(_visible_controls(child))
	return result


## The part of a label that its text occupies, by its alignment.
static func _text_rect(label: Label) -> Rect2:
	var rect := label.get_global_rect()
	var needed := label.get_minimum_size().min(rect.size)
	var free := rect.size - needed
	var offset := Vector2.ZERO
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			offset.x = free.x / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			offset.x = free.x
	match label.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			offset.y = free.y / 2.0
		VERTICAL_ALIGNMENT_BOTTOM:
			offset.y = free.y
	return Rect2(rect.position + offset, needed)


static func _text(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	return ""
