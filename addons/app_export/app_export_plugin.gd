@tool
extends EditorExportPlugin
## Adds the removal lines of docs/android/permissions.md#removed to the Android manifest, the
## same in debug and release, so that no library can add those permissions. Adds nothing else.

## The removed permissions, in the order of the document.
const REMOVED_PERMISSIONS: Array[String] = [
	"android.permission.ACCESS_COARSE_LOCATION",
	"android.permission.ACCESS_FINE_LOCATION",
	"android.permission.ACCESS_ADSERVICES_TOPICS",
	"android.permission.ACCESS_ADSERVICES_ATTRIBUTION",
	"android.permission.ACCESS_ADSERVICES_AD_ID",
	"android.permission.AD_ID",
	"android.permission.READ_BASIC_PHONE_STATE",
	"android.permission.WAKE_LOCK",
	"android.permission.FOREGROUND_SERVICE",
]


func _get_name() -> String:
	return "AppExport"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_manifest_element_contents(
	_platform: EditorExportPlatform, _debug: bool
) -> String:
	return removal_lines()


## The lines for the element manifest; static so that a test can read them without the editor.
static func removal_lines() -> String:
	var lines: PackedStringArray = []
	for permission: String in REMOVED_PERMISSIONS:
		lines.append('<uses-permission android:name="%s" tools:node="remove" />' % permission)
	return "\n".join(lines) + "\n"
