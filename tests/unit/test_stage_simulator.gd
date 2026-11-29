class_name TestStageSimulator
extends RefCounted

const CORE_FILES: Array[String] = [
	"res://src/data/stage_catalog.gd",
	"res://src/core/stage_simulator.gd",
]


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 1.4 — StageCatalog & StageSimulator")
	_test_stage_catalog(t)
	_test_tick_and_defeat_caught(t)
	_test_moves_knockback_and_victory(t)
	_test_dead_board_and_hazards(t)
	_test_core_purity(t)


static func _test_stage_catalog(t: RefCounted) -> void:
	t.assert_eq(StageCatalog.get_stage_count(), 6, "Campaign defines exactly 6 stages")
	var s1: Dictionary = StageCatalog.get_stage(1)
	var s3: Dictionary = StageCatalog.get_stage(3)
	var s6: Dictionary = StageCatalog.get_stage(6)
	t.assert_eq(str(s1.get("boss_id", "")), "noodle_rex", "Stage 1 boss is Noodle Rex")
	t.assert_eq(str(s3.get("boss_id", "")), "frost_octozilla", "Stage 3 boss is Frost Octo-Zilla")
	t.assert_eq(str(s6.get("boss_id", "")), "magma_dragon", "Stage 6 boss is Magma Dragon")
	t.assert_true(float(s6["target_fullness"]) > float(s1["target_fullness"]), "Stage 6 appetite exceeds Stage 1")
	t.assert_true(int(s6["coin_reward"]) > int(s1["coin_reward"]), "Stage 6 coin reward exceeds Stage 1")
	t.assert_true(StageCatalog.get_stage(99).is_empty(), "Invalid stage ID returns empty dict")


static func _test_tick_and_defeat_caught(t: RefCounted) -> void:
	var sim: StageSimulator = StageSimulator.new(1, 101)
	t.assert_eq(sim.state, StageSimulator.RunState.ACTIVE, "New stage starts ACTIVE")
	t.assert_eq(sim.tray.size(), 3, "New stage deals 3 initial tray pieces")

	# Compare base speed vs Turbo Speed upgrade
	var sim_turbo: StageSimulator = StageSimulator.new(1, 101, {"turbo_speed_mult": 1.5})
	sim.tick(10.0)
	sim_turbo.tick(10.0)
	t.assert_true(sim_turbo.distance > sim.distance, "Turbo Speed upgrade slows Kaiju approach")

	# Tick until caught (Stage 1: 100 distance / 2.2 speed ~= 45.45s)
	sim.tick(50.0)
	t.assert_eq(sim.distance, 0.0, "Distance clamps at 0.0 when caught")
	t.assert_eq(sim.state, StageSimulator.RunState.DEFEAT_CAUGHT, "Reaching 0 distance triggers DEFEAT_CAUGHT")
	t.assert_true(sim.is_finished(), "is_finished() returns true after defeat")


static func _test_moves_knockback_and_victory(t: RefCounted) -> void:
	var sim: StageSimulator = StageSimulator.new(1, 202)
	sim.distance = 60.0
	# Override tray with deterministic dot pieces for controlled win test
	sim.tray = [
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI),
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI),
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI),
	]

	# Prepare row 0 with 7 Chili cells so slot 0 triggers a pure Chili line (150 fp)
	for c: int in range(7):
		sim.board.set_cell(0, c, PieceCatalog.Flavor.CHILI)

	var res1: Dictionary = sim.apply_move(0, 0, 7)
	t.assert_true(bool(res1["placed"]), "Slot 0 move places cleanly")
	t.assert_eq(int(res1["total_firepower"]), 150, "Pure Chili clear deals 150 firepower")
	t.assert_eq(sim.fullness, 150.0, "Fullness advances to 150")
	t.assert_true(sim.distance > 60.0, "Firepower pushes Kaiju distance back")
	t.assert_false(bool(res1["tray_refilled"]), "Tray does not refill with 2 pieces left")

	# Consume remaining 2 pieces to test automatic tray refill
	sim.apply_move(1, 7, 0)
	var res3: Dictionary = sim.apply_move(2, 7, 1)
	t.assert_true(bool(res3["tray_refilled"]), "Placing 3rd piece automatically refills tray")
	t.assert_true(TrayGenerator.has_remaining_pieces(sim.tray), "Refilled tray has active pieces")

	# Push fullness over target (600) to trigger VICTORY
	sim.fullness = 550.0
	sim.tray[0] = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.BROTH)
	for c: int in range(7):
		sim.board.set_cell(1, c, PieceCatalog.Flavor.BROTH)
	var win_res: Dictionary = sim.apply_move(0, 1, 7)
	t.assert_eq(sim.state, StageSimulator.RunState.VICTORY, "Reaching target fullness triggers VICTORY")
	t.assert_eq(sim.get_fullness_ratio(), 1.0, "Victory fullness ratio is 1.0")
	t.assert_eq(int(win_res["state"]), StageSimulator.RunState.VICTORY, "Move result reports VICTORY")


static func _test_dead_board_and_hazards(t: RefCounted) -> void:
	# Dead-board defeat after move
	var sim_dead: StageSimulator = StageSimulator.new(1, 303)
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if (r + c) % 2 == 0:
				sim_dead.board.set_cell(r, c, PieceCatalog.Flavor.EGG)
	sim_dead.tray = [
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.BROTH),
		PieceCatalog.create_piece("square_2x2", PieceCatalog.Flavor.CHILI),
		{},
	]
	var dead_res: Dictionary = sim_dead.apply_move(0, 0, 1)
	t.assert_true(bool(dead_res["placed"]), "Final valid dot places cleanly")
	t.assert_eq(sim_dead.state, StageSimulator.RunState.DEFEAT_DEAD_BOARD, "Unplaceable remaining tray triggers DEFEAT_DEAD_BOARD")

	# Boss 1 hazard (road_stomp at 18s)
	var sim_b1: StageSimulator = StageSimulator.new(1, 404)
	var tick_b1: Dictionary = sim_b1.tick(18.5)
	var evs_b1: Array = tick_b1["hazard_events"]
	t.assert_eq(evs_b1.size(), 1, "Stage 1 triggers 1 road_stomp hazard after 18.5s")
	t.assert_eq(str((evs_b1[0] as Dictionary)["type"]), "road_stomp", "Boss 1 hazard type is road_stomp")

	# Boss 2 hazard (freeze_cell at 15s)
	var sim_b2: StageSimulator = StageSimulator.new(3, 505)
	var tick_b2: Dictionary = sim_b2.tick(15.5)
	var evs_b2: Array = tick_b2["hazard_events"]
	t.assert_eq(evs_b2.size(), 1, "Stage 3 triggers 1 freeze_cell hazard after 15.5s")
	var frozen_coord: Vector2i = (evs_b2[0] as Dictionary)["cell"]
	t.assert_true(sim_b2.board.is_cell_frozen(frozen_coord.y, frozen_coord.x), "Boss 2 hazard freezes targeted cell on board")

	# Boss 3 hazard (magma_sprint at 14s)
	var sim_b3: StageSimulator = StageSimulator.new(5, 606)
	var tick_b3: Dictionary = sim_b3.tick(14.5)
	var evs_b3: Array = tick_b3["hazard_events"]
	t.assert_eq(evs_b3.size(), 1, "Stage 5 triggers 1 magma_sprint hazard after 14.5s")
	var bonus_coord: Vector2i = (evs_b3[0] as Dictionary)["cell"]
	t.assert_true(sim_b3.board.is_cell_bonus(bonus_coord.y, bonus_coord.x), "Boss 3 hazard spawns spicy bonus tile")
	t.assert_true(sim_b3.sprint_remaining > 0.0, "Boss 3 hazard activates sprint burst timer")


static func _test_core_purity(t: RefCounted) -> void:
	for path: String in CORE_FILES:
		var src: String = FileAccess.get_file_as_string(path)
		t.assert_true(src.contains("extends RefCounted"), "%s extends RefCounted (D-008)" % path)
		t.assert_false(src.contains("extends Node"), "%s has no Node inheritance (D-008)" % path)
		t.assert_false(src.contains("res://src/scenes/"), "%s has no scene dependencies (D-008)" % path)
