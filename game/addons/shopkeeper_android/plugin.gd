@tool
extends EditorPlugin

var _export: EditorExportPlugin = null


func _enter_tree() -> void:
	_export = preload("res://addons/shopkeeper_android/speech_queries.gd").new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	if _export != null:
		remove_export_plugin(_export)
		_export = null
