class_name AudioHapticsManager
extends Node

const SFX_POOL_SIZE: int = 4

var _muted: bool = false
var _sdk_muted: bool = false
var _haptics_enabled: bool = true
var _bgm_player: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _last_sfx_played: String = ""
var _last_haptic_ms: int = 0


func _ready() -> void:
	ensure_players()


func ensure_players() -> void:
	if _bgm_player != null:
		return
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.volume_db = -10.0
	add_child(_bgm_player)

	for i: int in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SfxPlayer%d" % i
		p.volume_db = -4.0
		add_child(p)
		_sfx_players.append(p)


func apply_settings(settings: Dictionary) -> void:
	set_muted(bool(settings.get("muted", false)))
	set_haptics_enabled(bool(settings.get("haptics_enabled", true)))


func set_muted(muted: bool) -> void:
	_muted = muted
	if is_muted() and _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()


func set_sdk_muted(muted: bool) -> void:
	_sdk_muted = muted
	if is_muted() and _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()


func is_sdk_muted() -> bool:
	return _sdk_muted


func is_muted() -> bool:
	return _muted or _sdk_muted


func toggle_mute() -> bool:
	if _sdk_muted:
		return true
	set_muted(not _muted)
	if not is_muted():
		start_bgm()
	return is_muted()


func set_haptics_enabled(enabled: bool) -> void:
	_haptics_enabled = enabled


func is_haptics_enabled() -> bool:
	return _haptics_enabled


func play_sfx(sfx_id: String) -> bool:
	var stream: AudioStream = RetroSynthBank.get_sfx(sfx_id)
	if stream == null or is_muted():
		return false
	ensure_players()
	_last_sfx_played = sfx_id
	if is_inside_tree():
		var player: AudioStreamPlayer = _sfx_players[_sfx_cursor]
		_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
		player.stream = stream
		player.play()
	return true


func start_bgm() -> void:
	if is_muted():
		return
	ensure_players()
	var bgm: AudioStream = RetroSynthBank.get_bgm()
	if bgm == null:
		return
	if _bgm_player.stream != bgm:
		_bgm_player.stream = bgm
	if is_inside_tree() and not _bgm_player.playing:
		_bgm_player.play()


func stop_bgm() -> void:
	if _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()


func trigger_haptic(duration_ms: int = 18) -> bool:
	if not _haptics_enabled or duration_ms <= 0:
		return false
	_last_haptic_ms = duration_ms
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)
	return true


func get_last_sfx_played() -> String:
	return _last_sfx_played


func get_last_haptic_ms() -> int:
	return _last_haptic_ms
