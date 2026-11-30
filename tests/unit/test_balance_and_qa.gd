class_name TestBalanceAndQa
extends RefCounted

const CORE_DIR: String = "res://src/core"
const SRC_DIR: String = "res://src"
const MAX_LOC_LIMIT: int = 250


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 6.1 — Balance Curve, Aspect-Ratio Safe Area & Full QA Audit")
	_test_stage_balance_curve(t)
	_test_full_campaign_economy_sim(t)
	_test_aspect_ratio_safe_areas(t)
	_test_codebase_loc_and_purity_audit(t)


static func _test_stage_balance_curve(t: RefCounted) -> void:
	var stages: Array[Dictionary] = StageCatalog.get_all_stages()
	t.assert_eq(stages.size(), 6, "Exactly 6 campaign stages exist")

	var prev_fullness: float = 0.0
	var prev_reward: int = 0
	var monotonic_ok: bool = true
	var survival_ok: bool = true
	for s: Dictionary in stages:
		var fullness: float = float(s["target_fullness"])
		var reward: int = int(s["coin_reward"])
		var base_survival: float = float(s["start_distance"]) / float(s["approach_speed"])
		if fullness <= prev_fullness or reward <= prev_reward:
			monotonic_ok = false
		if base_survival < 25.0:
			survival_ok = false
		prev_fullness = fullness
		prev_reward = reward

	t.assert_true(monotonic_ok, "Appetite and coin rewards scale monotonically from Stage 1 to 6")
	t.assert_true(survival_ok, "Every stage provides >= 25.0s base survival window before knockback")


static func _test_full_campaign_economy_sim(t: RefCounted) -> void:
	var session: CampaignSession = CampaignSession.new()
	var total_upgrades_bought: int = 0

	for sid: int in range(1, 7):
		t.assert_true(session.is_stage_unlocked(sid), "Stage %d unlocked in sequential playthrough" % sid)
		var sim: StageSimulator = StageSimulator.new(sid, 700 + sid, session.get_upgrade_modifiers())
		sim.tick(3.0)
		t.assert_eq(sim.state, StageSimulator.RunState.ACTIVE, "Stage %d stays ACTIVE after 3s opening" % sid)
		session.record_victory(sid, sim.get_distance_ratio())
		for uid: String in UpgradeCatalog.get_upgrade_ids():
			if session.can_purchase_upgrade(uid):
				var res: Dictionary = session.purchase_upgrade(uid)
				if bool(res["purchased"]):
					total_upgrades_bought += 1

	t.assert_true(total_upgrades_bought >= 6, "Full 6-stage coin economy funds at least 6 Garage upgrades")
	t.assert_eq(session.unlocked_stage, 6, "Completing Stage 6 reaches max unlocked stage")


static func _test_aspect_ratio_safe_areas(t: RefCounted) -> void:
	const MAIN_SCRIPT := preload("res://src/scenes/main.gd")

	# 16:9 standard (no notch)
	var m169: Dictionary = MAIN_SCRIPT.compute_safe_margins(Rect2i(0, 0, 1080, 1920), Vector2i(1080, 1920), Vector2(1080, 1920))
	t.assert_eq(int(m169["top"]), 0, "16:9 unnotched screen has 0 top margin")
	t.assert_eq(int(m169["bottom"]), 0, "16:9 unnotched screen has 0 bottom margin")

	# 20:9 notched Android (1080x2400, 110px top, 64px bottom)
	var m209: Dictionary = MAIN_SCRIPT.compute_safe_margins(Rect2i(0, 110, 1080, 2226), Vector2i(1080, 2400), Vector2(1080, 1920))
	t.assert_true(int(m209["top"]) > 70 and int(m209["top"]) < 110, "20:9 top notch scales cleanly")
	t.assert_true(int(m209["bottom"]) > 40 and int(m209["bottom"]) < 70, "20:9 bottom gesture bar scales cleanly")

	# 21:9 ultra-tall (1080x2520, 96px top, 48px bottom)
	var m219: Dictionary = MAIN_SCRIPT.compute_safe_margins(Rect2i(0, 96, 1080, 2376), Vector2i(1080, 2520), Vector2(1080, 1920))
	t.assert_true(int(m219["top"]) > 60 and int(m219["top"]) < 90, "21:9 ultra-tall notch scales cleanly")

	# Anomalous/bogus OS safe-area rect clamps safely to <= 20% of viewport
	var bogus: Dictionary = MAIN_SCRIPT.compute_safe_margins(Rect2i(400, 900, 100, 100), Vector2i(1080, 1920), Vector2(1080, 1920))
	t.assert_true(int(bogus["top"]) <= 384, "Bogus top safe margin clamps <= 20% viewport height")
	t.assert_true(int(bogus["left"]) <= 216, "Bogus left safe margin clamps <= 20% viewport width")


static func _test_codebase_loc_and_purity_audit(t: RefCounted) -> void:
	var all_src_files: Array[String] = _collect_gd_files(SRC_DIR)
	t.assert_true(all_src_files.size() >= 15, "Codebase audit inspects all production .gd scripts")

	var all_under_limit: bool = true
	var all_core_pure: bool = true
	for path: String in all_src_files:
		var text: String = FileAccess.get_file_as_string(path)
		var lines: int = text.split("\n").size()
		if lines > MAX_LOC_LIMIT:
			all_under_limit = false
		if path.begins_with(CORE_DIR):
			if not text.contains("extends RefCounted") or text.contains("extends Node") or text.contains("res://src/scenes/"):
				all_core_pure = false

	t.assert_true(all_under_limit, "Every production script in res://src/ is strictly <= 250 LOC (D-008)")
	t.assert_true(all_core_pure, "Every core script in res://src/core/ is pure RefCounted (D-008)")


static func _collect_gd_files(dir_path: String) -> Array[String]:
	var results: Array[String] = []
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return results
	da.list_dir_begin()
	var entry: String = da.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			var full: String = "%s/%s" % [dir_path, entry]
			if da.current_is_dir():
				results.append_array(_collect_gd_files(full))
			elif entry.ends_with(".gd"):
				results.append(full)
		entry = da.get_next()
	da.list_dir_end()
	return results
