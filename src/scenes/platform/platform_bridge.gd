class_name PlatformBridge
extends Node

signal gameplay_state_changed(active: bool)
signal ad_started(ad_type: String)
signal ad_finished(ad_type: String, rewarded: bool)
signal ad_error(ad_type: String, reason: String)
signal sdk_mute_changed(muted: bool)
signal tab_visibility_changed(hidden: bool)

const CLOUD_SAVE_KEY: String = "kaiju_bento_save"

enum Backend {
	NOOP = 0,
	CRAZYGAMES = 1,
	POKI = 2,
}

var _backend: int = Backend.NOOP
var _loading_finished_sent: bool = false
var _gameplay_active: bool = false
var _ad_in_progress: bool = false
var _sdk_muted: bool = false
var _happytime_count: int = 0
var _mock_ad_succeed: bool = true
var _mock_ad_error_code: String = "adblock"
var _cloud_memory_fallback: Dictionary = {}

var _cb_ad_start: Variant = null
var _cb_ad_finish: Variant = null
var _cb_ad_error: Variant = null
var _cb_sdk_mute: Variant = null
var _cb_visibility: Variant = null


func _ready() -> void:
	detect_backend()


func detect_backend() -> int:
	_backend = Backend.NOOP
	if not OS.has_feature("web"):
		return _backend
	var detected: Variant = JavaScriptBridge.eval("window.__kbPlatform ? window.__kbPlatform.backend : 'noop'")
	var name_str: String = str(detected)
	var api: Variant = JavaScriptBridge.get_interface("__kbPlatform")
	if api != null:
		_cb_visibility = JavaScriptBridge.create_callback(_on_js_visibility)
		api.setVisibilityListener(_cb_visibility)
	if name_str == "crazygames":
		_backend = Backend.CRAZYGAMES
		if api != null:
			_cb_sdk_mute = JavaScriptBridge.create_callback(_on_js_sdk_mute)
			api.setMuteListener(_cb_sdk_mute)
	elif name_str == "poki":
		_backend = Backend.POKI
	return _backend


func get_backend() -> int:
	return _backend


func is_gameplay_active() -> bool:
	return _gameplay_active


func is_ad_in_progress() -> bool:
	return _ad_in_progress


func is_sdk_muted() -> bool:
	return _sdk_muted


func apply_sdk_mute(muted: bool) -> void:
	_sdk_muted = muted
	sdk_mute_changed.emit(muted)


func get_happytime_count() -> int:
	return _happytime_count


func set_mock_ad_behavior(succeed: bool, error_code: String = "adblock") -> void:
	_mock_ad_succeed = succeed
	_mock_ad_error_code = error_code


func notify_loading_finished() -> bool:
	if _loading_finished_sent:
		return false
	_loading_finished_sent = true
	if OS.has_feature("web") and _backend != Backend.NOOP:
		JavaScriptBridge.eval("if (window.__kbPlatform) window.__kbPlatform.loadingFinished();")
	return true


func notify_gameplay_start() -> bool:
	if _gameplay_active or _ad_in_progress:
		return false
	_gameplay_active = true
	if OS.has_feature("web") and _backend != Backend.NOOP:
		JavaScriptBridge.eval("if (window.__kbPlatform) window.__kbPlatform.gameplayStart();")
	gameplay_state_changed.emit(true)
	return true


func notify_gameplay_stop() -> bool:
	if not _gameplay_active:
		return false
	_gameplay_active = false
	if OS.has_feature("web") and _backend != Backend.NOOP:
		JavaScriptBridge.eval("if (window.__kbPlatform) window.__kbPlatform.gameplayStop();")
	gameplay_state_changed.emit(false)
	return true


func notify_happytime() -> void:
	_happytime_count += 1
	if OS.has_feature("web") and _backend == Backend.CRAZYGAMES:
		JavaScriptBridge.eval("if (window.__kbPlatform) window.__kbPlatform.happytime();")


func request_midgame_ad() -> bool:
	return _request_ad("midgame")


func request_rewarded_ad() -> bool:
	return _request_ad("rewarded")


func save_cloud_json(key: String, json_str: String) -> bool:
	if key.is_empty():
		return false
	_cloud_memory_fallback[key] = json_str
	if OS.has_feature("web"):
		var js_key: String = JSON.stringify(key)
		var js_val: String = JSON.stringify(json_str)
		return bool(JavaScriptBridge.eval("window.__kbPlatform ? window.__kbPlatform.saveData(%s, %s) : false" % [js_key, js_val]))
	return true


func load_cloud_json(key: String) -> String:
	if key.is_empty():
		return ""
	if OS.has_feature("web"):
		var js_key: String = JSON.stringify(key)
		var res: Variant = JavaScriptBridge.eval("window.__kbPlatform ? window.__kbPlatform.loadData(%s) : ''" % js_key)
		return str(res)
	return str(_cloud_memory_fallback.get(key, ""))


func save_session_to_cloud(session: CampaignSession) -> bool:
	if session == null:
		return false
	return save_cloud_json(CLOUD_SAVE_KEY, JSON.stringify(session.to_dict()))


func load_session_from_cloud(session: CampaignSession) -> bool:
	if session == null:
		return false
	var raw: String = load_cloud_json(CLOUD_SAVE_KEY)
	if raw.strip_edges().is_empty():
		return false
	var parser: JSON = JSON.new()
	if parser.parse(raw) != OK or not (parser.data is Dictionary):
		return false
	session.from_dict(parser.data as Dictionary)
	return true


func _on_js_sdk_mute(args: Array) -> void:
	apply_sdk_mute(bool(args[0]) if not args.is_empty() else false)


func _on_js_visibility(args: Array) -> void:
	var hidden: bool = bool(args[0]) if not args.is_empty() else false
	if hidden:
		_gameplay_active = false
	tab_visibility_changed.emit(hidden)


func _request_ad(ad_type: String) -> bool:
	if _ad_in_progress:
		return false
	if ad_type != "midgame" and ad_type != "rewarded":
		return false

	_ad_in_progress = true
	if OS.has_feature("web") and _backend != Backend.NOOP:
		_dispatch_web_ad(ad_type)
		return true

	# Deterministic NOOP / headless simulation
	ad_started.emit(ad_type)
	if _mock_ad_succeed:
		_ad_in_progress = false
		ad_finished.emit(ad_type, ad_type == "rewarded")
	else:
		_ad_in_progress = false
		ad_error.emit(ad_type, _mock_ad_error_code)
	return true


func _dispatch_web_ad(ad_type: String) -> void:
	_cb_ad_start = JavaScriptBridge.create_callback(_on_js_ad_start)
	_cb_ad_finish = JavaScriptBridge.create_callback(_on_js_ad_finish)
	_cb_ad_error = JavaScriptBridge.create_callback(_on_js_ad_error)
	var api: Variant = JavaScriptBridge.get_interface("__kbPlatform")
	if api != null:
		api.requestAd(ad_type, _cb_ad_start, _cb_ad_finish, _cb_ad_error)
	else:
		_ad_in_progress = false
		ad_error.emit(ad_type, "unavailable")


func _on_js_ad_start(args: Array) -> void:
	var ad_type: String = str(args[0]) if not args.is_empty() else "midgame"
	ad_started.emit(ad_type)


func _on_js_ad_finish(args: Array) -> void:
	_ad_in_progress = false
	var ad_type: String = str(args[0]) if args.size() > 0 else "midgame"
	var rewarded: bool = bool(args[1]) if args.size() > 1 else false
	ad_finished.emit(ad_type, rewarded)


func _on_js_ad_error(args: Array) -> void:
	_ad_in_progress = false
	var ad_type: String = str(args[0]) if args.size() > 0 else "midgame"
	var reason: String = str(args[1]) if args.size() > 1 else "error"
	ad_error.emit(ad_type, reason)
