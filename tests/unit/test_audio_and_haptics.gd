class_name TestAudioAndHaptics
extends RefCounted

const TEST_SAVE_PATH: String = "user://test_audio_settings_save.json"


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 5.3 — RetroSynthBank, AudioHapticsManager & Mute Persistence")
	SaveManager.delete_save(TEST_SAVE_PATH)
	_test_retro_synth_bank(t)
	_test_audio_haptics_manager(t)
	_test_main_audio_integration(t)
	SaveManager.delete_save(TEST_SAVE_PATH)


static func _test_retro_synth_bank(t: RefCounted) -> void:
	RetroSynthBank.clear_cache()
	var ids: Array[String] = RetroSynthBank.get_sfx_ids()
	t.assert_eq(ids.size(), 6, "RetroSynthBank provides all 6 SFX tracks")

	var all_valid: bool = true
	for sid: String in ids:
		var wav: AudioStreamWAV = RetroSynthBank.get_sfx(sid) as AudioStreamWAV
		if wav == null or wav.data.size() < 200:
			all_valid = false
	t.assert_true(all_valid, "All 6 procedural SFX synthesize valid non-empty PCM AudioStreamWAV")

	var bgm: AudioStreamWAV = RetroSynthBank.get_bgm() as AudioStreamWAV
	t.assert_true(bgm != null and bgm.data.size() > 10000, "Highway BGM synthesizes valid PCM loop")
	t.assert_eq(bgm.loop_mode, AudioStreamWAV.LOOP_FORWARD, "Highway BGM enables LOOP_FORWARD")


static func _test_audio_haptics_manager(t: RefCounted) -> void:
	var mgr: AudioHapticsManager = AudioHapticsManager.new()
	t.assert_false(mgr.is_muted(), "Audio starts unmuted by default")
	t.assert_true(mgr.play_sfx("snap"), "play_sfx('snap') succeeds when unmuted")
	t.assert_eq(mgr.get_last_sfx_played(), "snap", "Tracks last played SFX")

	t.assert_true(mgr.toggle_mute(), "toggle_mute switches to muted")
	t.assert_false(mgr.play_sfx("cannon"), "play_sfx returns false while muted")

	t.assert_true(mgr.trigger_haptic(22), "trigger_haptic succeeds when enabled")
	t.assert_eq(mgr.get_last_haptic_ms(), 22, "Records haptic pulse duration")
	mgr.set_haptics_enabled(false)
	t.assert_false(mgr.trigger_haptic(22), "trigger_haptic returns false when disabled")
	mgr.free()


static func _test_main_audio_integration(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.set("save_path", TEST_SAVE_PATH)
	main_node.call("setup_bento_views", 1)

	var mgr: AudioHapticsManager = main_node.get("audio_manager") as AudioHapticsManager
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus
	t.assert_true(mgr != null, "Main mounts AudioHapticsManager")

	bus.on_grid_move_applied({"placed": true, "lines_cleared": 0, "total_firepower": 0})
	t.assert_eq(mgr.get_last_sfx_played(), "snap", "Placing a piece plays snap SFX")

	bus.on_grid_move_applied({
		"placed": true,
		"lines_cleared": 1,
		"total_firepower": 100,
		"new_streak": 1,
		"same_flavor_lines": 0,
		"cleared_cell_flavors": {Vector2i(0, 0): PieceCatalog.Flavor.BROTH},
	})
	t.assert_eq(mgr.get_last_sfx_played(), "cannon", "Line clear fires cannon SFX")
	t.assert_true(mgr.get_last_haptic_ms() >= 20, "Line clear triggers haptic pulse")

	main_node.call("toggle_mute")
	t.assert_true(mgr.is_muted(), "Main.toggle_mute mutes audio_manager")

	var reloaded: CampaignSession = CampaignSession.new()
	t.assert_true(SaveManager.load_session(reloaded, TEST_SAVE_PATH), "Mute toggle persists via SaveManager")
	t.assert_true(bool(reloaded.settings["muted"]), "Reloaded session preserves muted=true")
	main_node.free()
