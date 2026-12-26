class_name GameDefinition
extends Resource
## One file per game, read-only at run time. Validated and kept by GameRegistry
## (docs/architecture/data-models.md#gamedefinition-resource).

## Identifier; never changed after release, because records use it.
@export var id: StringName
## A proper name of 1 to 13 characters, not translated.
@export var title: String
@export var genre_key: StringName
@export var goal_key: StringName
@export var controls_key: StringName
## 480 × 480 px.
@export var icon: Texture2D
## Named by path so that the library does not load the game.
@export_file_path("*.tscn") var scene_path: String
## Names only; a cue finds its file by its name. At most 16.
@export var sound_cues: Array[StringName] = []
