@tool
extends EditorPlugin
## К моменту скачивания PCK картинка уже должна быть в браузере.
## Обычный PNG экспортирует Godot. Рядом кладём зимний вариант.
class Postcard extends EditorExportPlugin:
	func _get_name() -> String:
		return "KotogradWinterSplash"

	func _export_begin(features: PackedStringArray, _debug: bool, path: String, _flags: int) -> void:
		if not features.has("web") or path.get_extension() != "html":
			return
		var source := ProjectSettings.globalize_path("res://splash_winter.png")
		var target := ProjectSettings.globalize_path(path.get_basename() + ".winter.png")
		if DirAccess.copy_absolute(source,target) != OK:
			push_error("Cannot export winter splash to " + target)


var exporter := Postcard.new()


func _enter_tree() -> void:
	add_export_plugin(exporter)


func _exit_tree() -> void:
	remove_export_plugin(exporter)
