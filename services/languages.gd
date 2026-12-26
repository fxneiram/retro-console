class_name Languages
extends RefCounted
## The active languages: the only place in the code that names a language
## (docs/architecture/project-structure.md#languages). The first is used when none
## matches.

const ACTIVE: Array[StringName] = [&"es"]
## The stored choice that follows the device.
const AUTO := &"auto"


## The language to use: [param choice] if it is active, otherwise the language part
## of [param locale] if it is active, otherwise the first of [param active].
static func resolve(locale: String, choice: StringName, active: Array[StringName]) -> StringName:
	if choice != AUTO and active.has(choice):
		return choice
	var language := StringName(locale.get_slice("_", 0).get_slice("-", 0).to_lower())
	if active.has(language):
		return language
	return active[0]
