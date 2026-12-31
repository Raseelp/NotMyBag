@tool
extends EditorPlugin
## Only adds the ads libraries to the Android build. The game talks to them in ads.gd.
## The .aar files come from github.com/poingstudios/godot-admob-plugin 5.1.0, template for Godot 4.7.2.

## The game's ID in AdMob; it belongs with the ad units in ads.gd. Google's test app: ca-app-pub-3940256099942544~3347511713
const APP_ID := "ca-app-pub-7034788807201169~2799595014"

var _export := AndroidLibrary.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)


class AndroidLibrary extends EditorExportPlugin:
	func _get_name() -> String:
		return "AdMobAndroid"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([
			"res://addons/admob_android/poing-godot-admob-ads-release.aar",
			"res://addons/admob_android/poing-godot-admob-core-release.aar",
		])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([
			"com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0",
			"androidx.constraintlayout:constraintlayout:2.2.0",
		])

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % APP_ID
