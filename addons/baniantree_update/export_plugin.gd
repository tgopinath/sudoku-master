@tool
extends EditorPlugin

var _export: UpdateExport

func _enter_tree() -> void:
	_export = UpdateExport.new()
	add_export_plugin(_export)

func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class UpdateExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "BaniantreeUpdate"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _with_gradle() -> bool:
		return get_option("gradle_build/use_gradle_build") == true

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["baniantree_update/baniantree-update.aar"]) if _with_gradle() else PackedStringArray()

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.android.play:app-update:2.1.0"]) if _with_gradle() else PackedStringArray()
