extends RefCounted
## Google's in-app update library, called straight from here. updater.gd decides what to do with it.
## Google answers later, through "tasks" that are asked if they are done yet.

const LIBRARY := "com.google.android.play.core.appupdate."
const FLEXIBLE := 0             # AppUpdateType: downloads while the player goes on
const OK := -1                  # Activity.RESULT_OK

var _manager: Object = null
var _options: Object = null
var _activity: Object = null
var _asked: Object = null       # the running question
var _info: Object = null        # the last answer; it can open Google's window only once
var _window: Object = null


## Is there anything to talk to? Not on a computer, or in a build without the library.
func connect_to_play() -> bool:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return false
	var java := Engine.get_singleton("JavaClassWrapper")
	_activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var factory: Object = java.wrap(LIBRARY + "AppUpdateManagerFactory")
	var options: Object = java.wrap(LIBRARY + "AppUpdateOptions")
	if _activity == null or factory == null or options == null:
		return false
	_manager = factory.create(_activity)
	_options = options.defaultOptions(FLEXIBLE)
	return _manager != null and _options != null


func ask() -> void:
	_info = null
	_asked = _manager.getAppUpdateInfo()


## null = no answer yet, empty = it failed.
func answer() -> Variant:
	if _asked == null:
		return {}
	if not _asked.isComplete():
		return null
	if not _asked.isSuccessful():
		if OS.is_debug_build():
			var e: Object = _asked.getException()
			print("In-app update: no answer from Play, code ", e.getErrorCode() if e and e.has_java_method("getErrorCode") else "unknown")
		return {}
	_info = _asked.getResult()
	if _info == null:
		return {}
	return {
		"code": _info.availableVersionCode(),
		"availability": _info.updateAvailability(),
		"allowed": _info.isUpdateTypeAllowed(FLEXIBLE),
		"status": _info.installStatus(),
		"bytes": _info.bytesDownloaded(),
		"total": _info.totalBytesToDownload(),
	}


func open_window() -> void:
	_window = _manager.startUpdateFlow(_info, _activity, _options) if _info else null


## null = still open, true = the player said yes.
func window_result() -> Variant:
	if _window == null:
		return false
	if not _window.isComplete():
		return null
	if not _window.isSuccessful():
		return false
	var result: Variant = _window.getResult()
	return result == OK if result is int else true


func install() -> void:
	_manager.completeUpdate()
