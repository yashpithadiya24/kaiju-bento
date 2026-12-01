class_name TestPlatformBridge
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 7.1 — PlatformBridge & CrazyGames SDK v3")
	_test_bridge_lifecycle_and_idempotency(t)
	_test_ad_callbacks_and_mute_lock(t)
	_test_main_and_html_head(t)
	_test_cloud_session_and_sdk_mute(t)


static func _test_bridge_lifecycle_and_idempotency(t: RefCounted) -> void:
	var pb: PlatformBridge = PlatformBridge.new()
	t.assert_eq(pb.get_backend(), PlatformBridge.Backend.NOOP, "Headless mode defaults to NOOP backend")
	t.assert_true(pb.notify_loading_finished(), "notify_loading_finished fires once")
	t.assert_false(pb.notify_loading_finished(), "Duplicate notify_loading_finished is ignored")

	t.assert_true(pb.notify_gameplay_start(), "First gameplayStart succeeds")
	t.assert_false(pb.notify_gameplay_start(), "Duplicate gameplayStart is suppressed (CrazyGames/Poki rule)")
	t.assert_true(pb.is_gameplay_active(), "is_gameplay_active is true")

	t.assert_true(pb.notify_gameplay_stop(), "First gameplayStop succeeds")
	t.assert_false(pb.notify_gameplay_stop(), "Duplicate gameplayStop is suppressed")
	t.assert_false(pb.is_gameplay_active(), "is_gameplay_active is false")

	t.assert_true(pb.save_cloud_json("test_k", "{\"ok\":true}"), "save_cloud_json stores value")
	t.assert_eq(pb.load_cloud_json("test_k"), "{\"ok\":true}", "load_cloud_json reads back stored value")
	pb.free()


static func _test_ad_callbacks_and_mute_lock(t: RefCounted) -> void:
	var pb: PlatformBridge = PlatformBridge.new()
	var events: Array[String] = []
	pb.ad_started.connect(func(k: String) -> void: events.append("start:" + k))
	pb.ad_finished.connect(func(k: String, r: bool) -> void: events.append("finish:" + k + ":" + str(r)))
	pb.ad_error.connect(func(k: String, err: String) -> void: events.append("err:" + k + ":" + err))

	pb.set_mock_ad_behavior(true)
	t.assert_true(pb.request_rewarded_ad(), "Rewarded ad request succeeds")
	t.assert_true(events.has("start:rewarded"), "Emits ad_started for rewarded")
	t.assert_true(events.has("finish:rewarded:true"), "Emits ad_finished(rewarded=true)")
	t.assert_false(pb.is_ad_in_progress(), "Ad in-progress resets after completion")

	events.clear()
	pb.set_mock_ad_behavior(false, "adblock")
	t.assert_true(pb.request_rewarded_ad(), "AdBlock rewarded request resolves without crash")
	t.assert_true(events.has("err:rewarded:adblock"), "Emits ad_error on AdBlock")
	t.assert_false(events.has("finish:rewarded:true"), "Does NOT grant reward on adError")
	pb.free()


static func _test_main_and_html_head(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var pb: PlatformBridge = main_node.get("platform_bridge") as PlatformBridge
	var audio: AudioHapticsManager = main_node.get("audio_manager") as AudioHapticsManager
	t.assert_true(pb != null, "Main mounts PlatformBridge")

	main_node.call("start_stage", 1)
	t.assert_true(pb.is_gameplay_active(), "start_stage activates gameplayStart")
	main_node.call("open_stage_map")
	t.assert_false(pb.is_gameplay_active(), "open_stage_map fires gameplayStop")

	# Verify user-muted preference is preserved across ad lifecycle
	audio.set_muted(true)
	pb.set_mock_ad_behavior(true)
	pb.request_midgame_ad()
	t.assert_true(audio.is_muted(), "Ad completion never unmutes a manually muted player")

	# Verify CrazyGames HTML head snippet exists and loads SDK v3
	t.assert_true(FileAccess.file_exists("res://web/crazygames_head.html"), "web/crazygames_head.html exists")
	var html: String = FileAccess.get_file_as_string("res://web/crazygames_head.html")
	t.assert_true(html.contains("crazygames-sdk-v3.js"), "HTML head loads CrazyGames SDK v3")
	t.assert_true(html.contains("SDK.init()"), "HTML head initializes CrazyGames SDK v3")
	t.assert_true(html.contains("addSettingsChangeListener") and html.contains("muteAudio"), "HTML head subscribes to CrazyGames muteAudio settings")
	main_node.free()


static func _test_cloud_session_and_sdk_mute(t: RefCounted) -> void:
	var pb: PlatformBridge = PlatformBridge.new()
	var sess_a: CampaignSession = CampaignSession.new()
	sess_a.record_victory(1, 0.70)
	sess_a.purchase_upgrade("cannon_power")
	t.assert_true(pb.save_session_to_cloud(sess_a), "save_session_to_cloud serializes CampaignSession")

	var sess_b: CampaignSession = CampaignSession.new()
	t.assert_true(pb.load_session_from_cloud(sess_b), "load_session_from_cloud restores CampaignSession")
	t.assert_eq(sess_b.unlocked_stage, 2, "Cloud load restores unlocked_stage == 2")
	t.assert_eq(sess_b.coins, 20, "Cloud load restores remaining coins == 20")
	t.assert_eq(sess_b.get_upgrade_level("cannon_power"), 1, "Cloud load restores cannon_power level 1")
	pb.free()

	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)
	var main_pb: PlatformBridge = main_node.get("platform_bridge") as PlatformBridge
	var audio: AudioHapticsManager = main_node.get("audio_manager") as AudioHapticsManager

	main_pb.apply_sdk_mute(true)
	t.assert_true(audio.is_muted(), "SDK muteAudio=true mutes AudioHapticsManager")
	main_node.call("toggle_mute")
	t.assert_true(audio.is_muted(), "SDK muteAudio takes priority over in-game toggle_mute")
	main_pb.apply_sdk_mute(false)
	t.assert_false(audio.is_muted(), "Clearing SDK muteAudio restores unmuted state when user mute is off")
	main_node.free()
