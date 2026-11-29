class_name TestStageFlow
extends RefCounted

const CORE_FILES: Array[String] = [
	"res://src/core/campaign_session.gd",
]


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 3.4 — CampaignSession & Full Stage Flow")
	_test_campaign_session(t)
	_test_full_stage_flow_loop(t)
	_test_core_purity(t)


static func _test_campaign_session(t: RefCounted) -> void:
	var session: CampaignSession = CampaignSession.new()
	t.assert_eq(session.unlocked_stage, 1, "Campaign starts with Stage 1 unlocked")
	t.assert_eq(session.coins, 0, "Campaign starts with 0 coins")
	t.assert_true(session.is_stage_unlocked(1), "Stage 1 is unlocked")
	t.assert_false(session.is_stage_unlocked(2), "Stage 2 starts locked")

	var s1: Dictionary = session.record_victory(1, 0.70)
	t.assert_eq(int(s1["coins_earned"]), 100, "Stage 1 victory pays 100 coins")
	t.assert_eq(int(s1["stars"]), 3, "High remaining distance (>=0.55) earns 3 stars")
	t.assert_eq(session.coins, 100, "Session coins update to 100")
	t.assert_true(session.is_stage_unlocked(2), "Stage 1 victory unlocks Stage 2")
	t.assert_eq(int(s1["next_stage_id"]), 2, "Stage 1 next_stage_id is 2")

	session.unlocked_stage = 6
	var s6: Dictionary = session.record_victory(6, 0.10)
	t.assert_eq(int(s6["stars"]), 1, "Low remaining distance (<0.25) earns 1 star")
	t.assert_eq(session.unlocked_stage, 6, "Stage 6 victory clamps unlocked_stage to 6")
	t.assert_eq(int(s6["next_stage_id"]), -1, "Stage 6 has no next stage (-1)")


static func _test_full_stage_flow_loop(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var overlay: GameFlowOverlay = main_node.get("flow_overlay") as GameFlowOverlay
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus
	var session: CampaignSession = main_node.get("session") as CampaignSession

	t.assert_true(overlay != null, "Main mounts GameFlowOverlay")
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.GAMEPLAY, "Direct setup_bento_views starts in GAMEPLAY")

	main_node.call("open_title_screen")
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.TITLE, "open_title_screen shows TITLE")
	t.assert_true(overlay.visible, "Overlay visible on TITLE")
	t.assert_false(bus.chase_active, "Chase paused on TITLE")

	main_node.call("open_stage_map")
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.STAGE_MAP, "open_stage_map shows STAGE_MAP")

	main_node.call("start_stage", 1)
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.GAMEPLAY, "start_stage enters GAMEPLAY")
	t.assert_false(overlay.visible, "Overlay hidden during GAMEPLAY")
	t.assert_true(bus.chase_active, "Chase active during GAMEPLAY")

	# Simulate VICTORY transition
	main_node.call("_on_stage_state_changed", StageSimulator.RunState.VICTORY)
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.VICTORY, "Victory shows VICTORY modal")
	t.assert_true(overlay.visible, "Overlay visible on VICTORY")
	t.assert_false(bus.chase_active, "Chase paused on VICTORY")
	t.assert_eq(session.coins, 100, "Victory awards Stage 1 coins")
	t.assert_true(session.is_stage_unlocked(2), "Victory unlocks Stage 2")

	# Simulate DEFEAT transition + retry
	main_node.call("start_stage", 2)
	main_node.call("_on_stage_state_changed", StageSimulator.RunState.DEFEAT_CAUGHT)
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.DEFEAT, "Defeat shows DEFEAT modal")
	t.assert_false(bus.chase_active, "Chase paused on DEFEAT")

	main_node.call("start_stage", 2)
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.GAMEPLAY, "Retry returns cleanly to GAMEPLAY")
	t.assert_true(bus.chase_active, "Chase resumes on retry")

	main_node.free()


static func _test_core_purity(t: RefCounted) -> void:
	for path: String in CORE_FILES:
		var src: String = FileAccess.get_file_as_string(path)
		t.assert_true(src.contains("extends RefCounted"), "%s extends RefCounted (D-008)" % path)
		t.assert_false(src.contains("extends Node"), "%s has no Node inheritance (D-008)" % path)
		t.assert_false(src.contains("res://src/scenes/"), "%s has no scene dependencies (D-008)" % path)
