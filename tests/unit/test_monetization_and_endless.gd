class_name TestMonetizationAndEndless
extends RefCounted

const TEST_SAVE_PATH: String = "user://test_monetization_save.json"


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 7.3 — Compliant Ads & Endless Tokyo Express")
	SaveManager.delete_save(TEST_SAVE_PATH)
	_test_endless_mode_rules(t)
	_test_monetization_ads_and_revive(t)
	_test_core_purity(t)
	SaveManager.delete_save(TEST_SAVE_PATH)


static func _test_endless_mode_rules(t: RefCounted) -> void:
	var w1: Dictionary = EndlessModeRules.build_wave_config(1)
	var w2: Dictionary = EndlessModeRules.build_wave_config(2)
	var w3: Dictionary = EndlessModeRules.build_wave_config(3)
	var w4: Dictionary = EndlessModeRules.build_wave_config(4)
	t.assert_eq(str(w1["boss_id"]), "noodle_rex", "Endless Wave 1 features Noodle Rex")
	t.assert_eq(str(w2["boss_id"]), "frost_octozilla", "Endless Wave 2 features Frost Octo-Zilla")
	t.assert_eq(str(w3["boss_id"]), "magma_dragon", "Endless Wave 3 features Magma Dragon")
	t.assert_eq(str(w4["boss_id"]), "noodle_rex", "Endless Wave 4 cycles back to Noodle Rex")
	t.assert_true(float(w4["target_fullness"]) > float(w1["target_fullness"]), "Endless fullness scales across waves")

	var s: CampaignSession = CampaignSession.new()
	t.assert_false(s.is_endless_unlocked(), "Endless starts locked before Stage 6 clear")
	s.record_victory(6, 0.50)
	t.assert_true(s.is_endless_unlocked(), "Clearing Stage 6 unlocks Endless Mode")
	s.record_endless_wave(3, 200)
	t.assert_eq(s.endless_best_wave, 3, "Endless best wave updates to 3")
	SaveManager.save_session(s, TEST_SAVE_PATH)
	var s2: CampaignSession = CampaignSession.new()
	SaveManager.load_session(s2, TEST_SAVE_PATH)
	t.assert_eq(s2.endless_best_wave, 3, "Endless best wave persists via SaveManager")


static func _test_monetization_ads_and_revive(t: RefCounted) -> void:
	var pb: PlatformBridge = PlatformBridge.new()
	var sess: CampaignSession = CampaignSession.new()
	sess.coins = 100
	var mc: MonetizationController = MonetizationController.new()
	mc.bind(pb, sess, TEST_SAVE_PATH)

	# 2x Coins rewarded ad success + no duplicate claim
	var double_ok: Array[bool] = []
	pb.set_mock_ad_behavior(true)
	t.assert_true(mc.request_double_coins(100, func(ok: bool) -> void: double_ok.append(ok)), "2x Coins rewarded request starts")
	t.assert_true(double_ok.size() == 1 and double_ok[0], "2x Coins callback confirms grant")
	t.assert_eq(sess.coins, 200, "2x Coins adds +100 bonus coins")
	t.assert_false(mc.can_double_coins(), "2x Coins cannot be claimed twice on same victory")

	# AdBlock error must NOT grant reward
	mc.reset_run_flags()
	pb.set_mock_ad_behavior(false, "adblock")
	var fail_res: Array[bool] = []
	mc.request_double_coins(100, func(ok: bool) -> void: fail_res.append(ok))
	t.assert_true(fail_res.size() == 1 and not fail_res[0], "AdBlock error reports false (no reward)")
	t.assert_eq(sess.coins, 200, "AdBlock error grants 0 coins")

	# Midgame ad continues cleanly even under AdBlock
	var continued: Array[bool] = []
	mc.run_midgame_then(func() -> void: continued.append(true))
	t.assert_true(continued.size() == 1 and continued[0], "Midgame ad continues cleanly under AdBlock")

	# Emergency Revive coin alternative (works with AdBlock, once per run)
	var sim: StageSimulator = StageSimulator.new(1, 909)
	sim.state = StageSimulator.RunState.DEFEAT_CAUGHT
	sim.distance = 0.0
	t.assert_true(mc.purchase_revive_with_coins(), "Coin-alternative revive succeeds with 200 coins")
	t.assert_eq(sess.coins, 150, "Coin revive deducts 50 coins")
	t.assert_false(mc.can_revive(), "Revive limited to once per run (CrazyGames policy)")
	MonetizationController.apply_revive_to_simulator(sim)
	t.assert_eq(sim.state, StageSimulator.RunState.ACTIVE, "Revive restores ACTIVE run state")
	t.assert_true(sim.distance >= sim.max_distance * 0.64, "Revive pushes Kaiju back to >=65% distance")

	mc.free()
	pb.free()


static func _test_core_purity(t: RefCounted) -> void:
	var src: String = FileAccess.get_file_as_string("res://src/core/endless_mode_rules.gd")
	t.assert_true(src.contains("extends RefCounted"), "endless_mode_rules.gd extends RefCounted (D-008)")
	t.assert_false(src.contains("extends Node"), "endless_mode_rules.gd has no Node inheritance (D-008)")
	t.assert_false(src.contains("res://src/scenes/"), "endless_mode_rules.gd has no scene dependencies (D-008)")
