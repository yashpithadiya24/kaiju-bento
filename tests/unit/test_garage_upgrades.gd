class_name TestGarageUpgrades
extends RefCounted

const CORE_FILES: Array[String] = [
	"res://src/core/upgrade_catalog.gd",
]


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 4.2 — Garage Upgrades & Simulator Injection")
	_test_upgrade_catalog_and_session(t)
	_test_garage_screen_and_simulator_wiring(t)
	_test_core_purity(t)


static func _test_upgrade_catalog_and_session(t: RefCounted) -> void:
	t.assert_eq(UpgradeCatalog.get_upgrade_ids().size(), 3, "Garage defines 3 upgrades")
	t.assert_eq(UpgradeCatalog.get_next_cost("cannon_power", 0), 80, "Level 1 Cannon Power costs 80 coins")
	t.assert_eq(UpgradeCatalog.get_next_cost("cannon_power", UpgradeCatalog.MAX_LEVEL), -1, "Maxed upgrade returns cost -1")

	var session: CampaignSession = CampaignSession.new()
	t.assert_false(session.can_purchase_upgrade("cannon_power"), "Cannot buy upgrade with 0 coins")
	var fail_res: Dictionary = session.purchase_upgrade("cannon_power")
	t.assert_false(bool(fail_res["purchased"]), "Purchase fails with insufficient coins")

	session.record_victory(1, 0.60) # +100 coins
	t.assert_true(session.can_purchase_upgrade("cannon_power"), "Stage 1 payout affords Level 1 upgrade")
	var ok_res: Dictionary = session.purchase_upgrade("cannon_power")
	t.assert_true(bool(ok_res["purchased"]), "Cannon Power Lv 1 purchase succeeds")
	t.assert_eq(session.get_upgrade_level("cannon_power"), 1, "Cannon Power advances to Lv 1")
	t.assert_eq(session.coins, 20, "80 coins deducted, leaving 20 coins")
	t.assert_false(session.can_purchase_upgrade("broth_heat"), "20 coins cannot buy another upgrade")

	var mods: Dictionary = session.get_upgrade_modifiers()
	t.assert_true(absf(float(mods["cannon_power_mult"]) - 1.18) < 0.001, "Lv 1 Cannon Power gives 1.18x multiplier")
	t.assert_eq(float(mods["broth_heat_bonus"]), 0.0, "Lv 0 Broth Heat gives 0.0 bonus")
	t.assert_eq(float(mods["turbo_speed_mult"]), 1.0, "Lv 0 Turbo Speed gives 1.0x")


static func _test_garage_screen_and_simulator_wiring(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var session: CampaignSession = main_node.get("session") as CampaignSession
	var overlay: GameFlowOverlay = main_node.get("flow_overlay") as GameFlowOverlay
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus

	session.coins = 300
	main_node.call("open_garage")
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.GARAGE, "open_garage shows GARAGE screen")
	t.assert_false(bus.chase_active, "Chase paused while in Garage")

	main_node.call("_on_upgrade_purchased", "cannon_power")
	main_node.call("_on_upgrade_purchased", "turbo_speed")
	t.assert_eq(session.get_upgrade_level("cannon_power"), 1, "Garage purchase increments cannon_power")
	t.assert_eq(session.get_upgrade_level("turbo_speed"), 1, "Garage purchase increments turbo_speed")

	main_node.call("start_stage", 1)
	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	t.assert_true(absf(sim.cannon_power_mult - 1.18) < 0.001, "Upgraded Cannon Power injects into StageSimulator")
	t.assert_true(absf(sim.turbo_speed_mult - 1.12) < 0.001, "Upgraded Turbo Speed injects into StageSimulator")
	main_node.free()


static func _test_core_purity(t: RefCounted) -> void:
	for path: String in CORE_FILES:
		var src: String = FileAccess.get_file_as_string(path)
		t.assert_true(src.contains("extends RefCounted"), "%s extends RefCounted (D-008)" % path)
		t.assert_false(src.contains("extends Node"), "%s has no Node inheritance (D-008)" % path)
		t.assert_false(src.contains("res://src/scenes/"), "%s has no scene dependencies (D-008)" % path)
