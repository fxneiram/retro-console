@tool
extends EditorPlugin
## Registers the export plugin of the app. Runs only in the editor; nothing in the app uses it
## (docs/android/configuration.md#the-gradle-project).

const AppExportPlugin := preload("res://addons/app_export/app_export_plugin.gd")

var _export_plugin: AppExportPlugin


func _enter_tree() -> void:
	_export_plugin = AppExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)
	_export_plugin = null
