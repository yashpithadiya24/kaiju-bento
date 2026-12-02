class_name TestStoreAndBoosters
extends RefCounted

const TEST_SAVE_PATH: String = "user://test_store_boosters_save.json"


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 8.2 — 3-Tab Store, Boosters & Truck Skins")
	SaveManager.delete_save(TEST_SAVE_PATH)
	_test_store_catalog_and_session(t)
	_test_simulator_boosters(t)
	_test_store_rewards_and_ui(t)
	_test_core_purity(t)
	SaveManager.delete_save(TEST_SAVE_PATH)


static func _test_store_catalog_and_session(t: RefCounted) -> void:
	t.assert_eq(StoreCatalog.get_booster_ids().size(), 3, "StoreCatalog defines 3 boosters")
	t.assert_eq(StoreCatalog.get_skin_ids().size(), 4, "StoreCatalog defines 4 truck skins")
	t.assert_eq(StoreCatalog.format_upgrade_green_delta("cannon_power", 0), "+18% POWER", "Cannon delta matches +18% POWER")
	t.assert_eq(StoreCatalog.format_upgrade_green_delta("broth_heat", 0), "+20% COMBO", "Broth delta matches +20% COMBO")
	t.assert_eq(StoreCatalog.format_upgrade_green_delta("turbo_speed", 0), "+12% SPEED", "Turbo delta matches +12% SPEED")

	var s: CampaignSession = CampaignSession.new()
	s.coins = 500
	t.assert_eq(s.get_booster_count("tray_reroll"), 1, "Fresh session starts with 1 Tray Reroll")
	t.assert_true(s.purchase_booster("turbo_freeze"), "Can buy Turbo Freeze with 500 coins")
	t.assert_eq(s.get_booster_count("turbo_freeze"), 1, "Turbo Freeze inventory increments to 1")
	t.assert_true(s.consume_booster("turbo_freeze"), "Consuming owned Turbo Freeze succeeds")
	t.assert_false(s.consume_booster("turbo_freeze"), "Consuming empty booster fails cleanly")

	var up_res: Dictionary = s.grant_free_upgrade("broth_heat")
	t.assert_true(bool(up_res.get("granted", false)), "grant_free_upgrade grants +1 level without coins")
	t.assert_eq(s.get_upgrade_level("broth_heat"), 1, "Broth Heat advances to Lv 1")

	var skin_res: Dictionary = s.purchase_or_equip_skin("cyber_neon")
	t.assert_true(bool(skin_res.get("ok", false)), "Unlocking cyber_neon skin succeeds")
	t.assert_true(s.is_skin_unlocked("cyber_neon"), "cyber_neon marked unlocked")
	t.assert_eq(s.equipped_skin, "cyber_neon", "cyber_neon auto-equipped")

	SaveManager.save_session(s, TEST_SAVE_PATH)
	var s2: CampaignSession = CampaignSession.new()
	t.assert_true(SaveManager.load_session(s2, TEST_SAVE_PATH), "Store session saves & loads")
	t.assert_eq(s2.equipped_skin, "cyber_neon", "Equipped skin persists through SaveManager")
	t.assert_true(s2.is_skin_unlocked("cyber_neon"), "Unlocked skin persists through SaveManager")
	t.assert_eq(s2.get_booster_count("tray_reroll"), 1, "Booster inventory persists through SaveManager")


static func _test_simulator_boosters(t: RefCounted) -> void:
	var sim: StageSimulator = StageSimulator.new(1, 42)
	var reroll: Dictionary = sim.apply_booster("tray_reroll")
	t.assert_true(bool(reroll.get("applied", false)) and bool(reroll.get("tray_refilled", false)), "tray_reroll applies & refills tray")

	var dist_before: float = sim.distance
	var mega: Dictionary = sim.apply_booster("mega_bowl")
	t.assert_true(bool(mega.get("applied", false)), "mega_bowl applies")
	t.assert_eq(int(mega.get("total_firepower", 0)), 160, "mega_bowl deals 160 base FP")
	t.assert_true(sim.fullness >= 160.0 and sim.distance > dist_before, "mega_bowl increases fullness and pushes Kaiju back")

	var freeze: Dictionary = sim.apply_booster("turbo_freeze")
	t.assert_true(bool(freeze.get("applied", false)), "turbo_freeze applies")
	var frozen_dist: float = sim.distance
	sim.tick(4.0)
	t.assert_eq(sim.distance, frozen_dist, "turbo_freeze holds Kaiju distance steady during tick")


static func _test_store_rewards_and_ui(t: RefCounted) -> void:
	var pb: PlatformBridge = PlatformBridge.new()
	var sess: CampaignSession = CampaignSession.new()
	var mc: MonetizationController = MonetizationController.new()
	mc.bind(pb, sess, TEST_SAVE_PATH)

	pb.set_mock_ad_behavior(true)
	var granted: Array[bool] = []
	t.assert_true(mc.request_store_reward("booster", "mega_bowl", func(ok: bool) -> void: granted.append(ok)), "Store rewarded booster ad starts")
	t.assert_true(granted.size() == 1 and granted[0], "Rewarded ad grants free booster")
	t.assert_eq(sess.get_booster_count("mega_bowl"), 1, "Mega Bowl count increments from 0 to 1")

	pb.set_mock_ad_behavior(false, "adblock")
	var denied: Array[bool] = []
	mc.request_store_reward("booster", "turbo_freeze", func(ok: bool) -> void: denied.append(ok))
	t.assert_true(denied.size() == 1 and not denied[0], "AdBlock error refuses free booster")
	t.assert_eq(sess.get_booster_count("turbo_freeze"), 0, "Turbo Freeze remains 0 under AdBlock")

	var overlay: GameFlowOverlay = GameFlowOverlay.new()
	overlay.show_garage(sess, "boosters")
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.GARAGE, "3-Tab Store opens cleanly on boosters tab")
	overlay.free()
	mc.free()
	pb.free()


static func _test_core_purity(t: RefCounted) -> void:
	var src: String = FileAccess.get_file_as_string("res://src/core/store_catalog.gd")
	t.assert_true(src.contains("extends RefCounted"), "store_catalog.gd extends RefCounted (D-008)")
	t.assert_false(src.contains("extends Node"), "store_catalog.gd has no Node inheritance (D-008)")
	t.assert_false(src.contains("res://src/scenes/"), "store_catalog.gd has no scene dependencies (D-008)")
