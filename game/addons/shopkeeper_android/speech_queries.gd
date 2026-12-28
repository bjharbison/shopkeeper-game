@tool
extends EditorExportPlugin

## Android 11+ hides the speech engine from an app that does not say it wants
## one. This adds that one line to the manifest. It is not a permission.
const QUERIES := "    <queries>\n        <intent>\n            <action android:name=\"android.intent.action.TTS_SERVICE\" />\n        </intent>\n    </queries>\n"


func _get_name() -> String:
	return "ShopkeeperAndroidSpeech"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
	return QUERIES
