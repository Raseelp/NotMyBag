@tool
extends EditorPlugin
## Only adds Google's library to the Android build. The game talks to it in play_update.gd.

var _export := AndroidLibrary.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class AndroidLibrary extends EditorExportPlugin:
	func _get_name() -> String:
		return "InAppUpdate"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.android.play:app-update:2.1.0"])
