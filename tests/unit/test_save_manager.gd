class_name TestSaveManager
extends RefCounted

const TEST_SAVE_PATH: String = "user://test_kaiju_bento_save.json"
const CORE_FILES: Array[String] = [
	"res://src/core/save_manager.gd",
]


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 4.3 — SaveManager Local Persistence")
	SaveManager.delete_save(TEST_SAVE_PATH)
	_test_missing_and_corrupt_save(t)
	_test_full_round_trip(t)
	_test_main_autosave_integration(t)
	_test_core_purity(t)
	SaveManager.delete_save(TEST_SAVE_PATH)


static func _test_missing_and_corrupt_save(t: RefCounted) -> void:
	var s: CampaignSession = CampaignSession.new()
	t.assert_false(SaveManager.load_session(s, TEST_SAVE_PATH), "Loading missing save returns false")
	t.assert_eq(s.unlocked_stage, 1, "Missing save preserves default unlocked_stage=1")

	var f: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	f.store_string("{corrupt_json")
	f.close()
	t.assert_false(SaveManager.load_session(s, TEST_SAVE_PATH), "Corrupt JSON returns false gracefully")
	t.assert_eq(s.coins, 0, "Corrupt JSON preserves default coins=0")
	SaveManager.delete_save(TEST_SAVE_PATH)


static func _test_full_round_trip(t: RefCounted) -> void:
	var a: CampaignSession = CampaignSession.new()
	a.record_victory(1, 0.72)
	a.purchase_upgrade("cannon_power")
	a.settings["muted"] = true
	a.settings["haptics_enabled"] = false

	t.assert_true(SaveManager.save_session(a, TEST_SAVE_PATH), "save_session writes JSON cleanly")

	var b: CampaignSession = CampaignSession.new()
	t.assert_true(SaveManager.load_session(b, TEST_SAVE_PATH), "load_session restores saved file")
	t.assert_eq(b.unlocked_stage, 2, "Restored unlocked_stage == 2")
	t.assert_eq(b.coins, 20, "Restored coins == 20 after 100 payout - 80 upgrade")
	t.assert_eq(b.get_stage_stars(1), 3, "Restored Stage 1 star rating == 3")
	t.assert_eq(b.get_upgrade_level("cannon_power"), 1, "Restored Cannon Power Lv 1")
	t.assert_true(bool(b.settings["muted"]), "Restored muted setting == true")
	t.assert_false(bool(b.settings["haptics_enabled"]), "Restored haptics_enabled == false")


static func _test_main_autosave_integration(t: RefCounted) -> void:
	SaveManager.delete_save(TEST_SAVE_PATH)
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.set("save_path", TEST_SAVE_PATH)
	main_node.call("setup_bento_views", 1)

	main_node.call("_on_stage_state_changed", StageSimulator.RunState.VICTORY)
	main_node.call("_on_upgrade_purchased", "turbo_speed")

	var reloaded: CampaignSession = CampaignSession.new()
	t.assert_true(SaveManager.load_session(reloaded, TEST_SAVE_PATH), "Main auto-saved victory and upgrade")
	t.assert_eq(reloaded.unlocked_stage, 2, "Auto-saved Stage 2 unlock persists")
	t.assert_eq(reloaded.get_upgrade_level("turbo_speed"), 1, "Auto-saved Turbo Speed Lv 1 persists")
	t.assert_eq(reloaded.coins, 20, "Auto-saved remaining coins persist")
	main_node.free()


static func _test_core_purity(t: RefCounted) -> void:
	for path: String in CORE_FILES:
		var src: String = FileAccess.get_file_as_string(path)
		t.assert_true(src.contains("extends RefCounted"), "%s extends RefCounted (D-008)" % path)
		t.assert_false(src.contains("extends Node"), "%s has no Node inheritance (D-008)" % path)
		t.assert_false(src.contains("res://src/scenes/"), "%s has no scene dependencies (D-008)" % path)
