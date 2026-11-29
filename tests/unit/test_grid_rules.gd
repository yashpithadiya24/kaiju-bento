class_name TestGridRules
extends RefCounted

const CORE_FILES: Array[String] = [
	"res://src/core/grid_rules.gd",
]


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 1.2 — GridRules Placement, Clears & Combo Math")
	_test_placement_validation(t)
	_test_single_and_cross_clears(t)
	_test_streak_synergy_and_hazards(t)
	_test_fit_check_and_purity(t)


static func _test_placement_validation(t: RefCounted) -> void:
	var board: BoardState = BoardState.new()
	var line4: Dictionary = PieceCatalog.create_piece("line_4h", PieceCatalog.Flavor.BROTH)
	var sq2: Dictionary = PieceCatalog.create_piece("square_2x2", PieceCatalog.Flavor.EGG)

	t.assert_true(GridRules.can_place_piece(board, line4, 0, 4), "line_4h fits at (row=0, col=4)")
	t.assert_false(GridRules.can_place_piece(board, line4, 0, 5), "line_4h rejected out-of-bounds at (0,5)")
	t.assert_false(GridRules.can_place_piece(board, sq2, 7, 0), "square_2x2 rejected out-of-bounds at row 7")

	var res: Dictionary = GridRules.place_piece(board, line4, 0, 4)
	t.assert_true(bool(res["placed"]), "Valid placement succeeds")
	t.assert_eq(board.get_occupied_count(), 4, "Board now has 4 occupied cells")
	t.assert_eq(int(res["total_firepower"]), 0, "Non-clearing move yields 0 firepower")

	# Reject overlap
	t.assert_false(GridRules.can_place_piece(board, sq2, 0, 3), "Overlap with occupied cell rejected")
	var bad: Dictionary = GridRules.place_piece(board, sq2, 0, 3, 2)
	t.assert_false(bool(bad["placed"]), "Invalid placement returns placed=false")
	t.assert_eq(int(bad["new_streak"]), 2, "Invalid placement preserves current streak")

	# Reject frozen cell
	board.set_cell_frozen(5, 5, true)
	var dot: Dictionary = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHIVE)
	t.assert_false(GridRules.can_place_piece(board, dot, 5, 5), "Cannot place on frozen cell")


static func _test_single_and_cross_clears(t: RefCounted) -> void:
	var board: BoardState = BoardState.new()
	# Fill row 3 cols 0..6 with mixed flavors
	for c: int in range(7):
		var flv: int = PieceCatalog.Flavor.BROTH if c % 2 == 0 else PieceCatalog.Flavor.TEMPURA
		board.set_cell(3, c, flv)

	var dot: Dictionary = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHIVE)
	var preview: Dictionary = GridRules.preview_clears(board, dot, 3, 7)
	t.assert_true(bool(preview["valid"]), "preview_clears valid for completing row 3")
	t.assert_eq((preview["rows"] as Array).size(), 1, "preview_clears predicts 1 row clear")
	t.assert_eq(board.get_occupied_count(), 7, "preview_clears does not mutate board")

	var res_row: Dictionary = GridRules.place_piece(board, dot, 3, 7, 0)
	t.assert_eq(int(res_row["lines_cleared"]), 1, "Single row clear reports 1 line")
	t.assert_eq(int(res_row["same_flavor_lines"]), 0, "Mixed-flavor row has 0 same-flavor lines")
	t.assert_eq(int(res_row["total_firepower"]), 100, "Single mixed row yields 100 firepower")
	t.assert_eq(int(res_row["new_streak"]), 1, "First clear advances streak to 1")
	t.assert_eq(board.get_occupied_count(), 0, "Cleared row empties all 8 cells")

	# Simultaneous cross-clear (row 2 + col 5 intersecting at (2, 5))
	for c: int in range(8):
		if c != 5:
			board.set_cell(2, c, PieceCatalog.Flavor.BROTH if c % 2 == 0 else PieceCatalog.Flavor.EGG)
	for r: int in range(8):
		if r != 2:
			board.set_cell(r, 5, PieceCatalog.Flavor.NARUTO if r % 2 == 0 else PieceCatalog.Flavor.TEMPURA)

	var res_cross: Dictionary = GridRules.place_piece(board, dot, 2, 5, 0)
	t.assert_eq(int(res_cross["lines_cleared"]), 2, "Cross-clear reports 2 lines")
	t.assert_eq((res_cross["cleared_cells"] as Array).size(), 15, "Cross-clear deduplicates intersection (15 cells)")
	t.assert_eq(float(res_cross["multi_line_mult"]), 1.5, "2-line clear gets 1.5x multi-line multiplier")
	t.assert_eq(int(res_cross["total_firepower"]), 300, "2 mixed lines at streak 1 yield 300 firepower")
	t.assert_eq(board.get_occupied_count(), 0, "Cross-clear empties board completely")


static func _test_streak_synergy_and_hazards(t: RefCounted) -> void:
	var board: BoardState = BoardState.new()
	# Full same-flavor Chili row + adjacent frozen cell + spicy bonus tile
	for c: int in range(7):
		board.set_cell(4, c, PieceCatalog.Flavor.CHILI)
	board.set_cell_bonus(4, 2, true)
	board.set_cell_frozen(5, 3, true)

	var chili_dot: Dictionary = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI)
	# Current streak = 1 -> becomes streak 2 (1.25x), same-flavor (1.5x), bonus tile (2.0x)
	# 100 * 1.0 * 1.25 * 1.5 * 1.0 * 2.0 = 375
	var res: Dictionary = GridRules.place_piece(board, chili_dot, 4, 7, 1, 1.0, 0.0)
	t.assert_eq(int(res["same_flavor_lines"]), 1, "Pure Chili row triggers same-flavor synergy")
	t.assert_eq(float(res["flavor_synergy_mult"]), 1.5, "Same-flavor synergy multiplier is 1.5x")
	t.assert_eq(float(res["streak_mult"]), 1.25, "Streak 2 gives 1.25x multiplier")
	t.assert_true(bool(res["bonus_triggered"]), "Spicy bonus tile detected on cleared line")
	t.assert_eq(int(res["total_firepower"]), 375, "Stacked streak + synergy + bonus tile = 375 firepower")
	t.assert_false(board.is_cell_bonus(4, 2), "Bonus flag clears after line clear")
	t.assert_false(board.is_cell_frozen(5, 3), "Adjacent frozen cell thaws after line clear")
	t.assert_eq((res["thawed_cells"] as Array).size(), 1, "thawed_cells lists 1 thawed cell")

	# Broth Heat + Cannon Power upgrade scaling on pure row (streak 0 -> 1)
	for c: int in range(7):
		board.set_cell(0, c, PieceCatalog.Flavor.CHILI)
	# 100 * 1.0 * 1.0 * (1.0 + 0.5 + 0.25) * 1.2 = 210
	var res_upg: Dictionary = GridRules.place_piece(board, chili_dot, 0, 7, 0, 1.2, 0.25)
	t.assert_eq(float(res_upg["flavor_synergy_mult"]), 1.75, "Broth Heat adds +0.25 to flavor synergy")
	t.assert_eq(int(res_upg["total_firepower"]), 210, "Cannon Power 1.2x + Broth Heat +0.25 = 210 firepower")

	# Streak resets to 0 on non-clearing placement
	var res_reset: Dictionary = GridRules.place_piece(board, chili_dot, 7, 7, 3)
	t.assert_eq(int(res_reset["new_streak"]), 0, "Non-clearing move resets streak to 0")


static func _test_fit_check_and_purity(t: RefCounted) -> void:
	var board: BoardState = BoardState.new()
	var sq2: Dictionary = PieceCatalog.create_piece("square_2x2", PieceCatalog.Flavor.BROTH)
	t.assert_true(GridRules.has_any_valid_placement(board, sq2), "square_2x2 fits on empty board")

	# Checkerboard fill: every 2x2 contains at least one occupied cell
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if (r + c) % 2 == 0:
				board.set_cell(r, c, PieceCatalog.Flavor.BROTH)
	t.assert_false(GridRules.has_any_valid_placement(board, sq2), "square_2x2 cannot fit on checkerboard")

	for path: String in CORE_FILES:
		var src: String = FileAccess.get_file_as_string(path)
		t.assert_true(src.contains("extends RefCounted"), "%s extends RefCounted (D-008)" % path)
		t.assert_false(src.contains("extends Node"), "%s has no Node inheritance (D-008)" % path)
		t.assert_false(src.contains("res://src/scenes/"), "%s has no scene dependencies (D-008)" % path)
