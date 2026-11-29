class_name TestBoardAndCatalog
extends RefCounted

const CORE_FILES: Array[String] = [
	"res://src/core/board_state.gd",
	"res://src/core/piece_catalog.gd",
]


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 1.1 — BoardState & PieceCatalog")
	_test_board_state(t)
	_test_piece_catalog(t)
	_test_core_purity(t)


static func _test_board_state(t: RefCounted) -> void:
	var board: BoardState = BoardState.new()
	t.assert_eq(board.get_occupied_count(), 0, "Fresh board starts with 0 occupied cells")
	t.assert_eq(board.get_empty_count(), 64, "Fresh board starts with 64 empty cells")
	t.assert_true(board.is_in_bounds(0, 0), "(0,0) is in bounds")
	t.assert_true(board.is_in_bounds(7, 7), "(7,7) is in bounds")
	t.assert_false(board.is_in_bounds(-1, 0), "(-1,0) is out of bounds")
	t.assert_false(board.is_in_bounds(8, 0), "(8,0) is out of bounds")
	t.assert_false(board.is_in_bounds(0, 8), "(0,8) is out of bounds")

	t.assert_true(board.set_cell(2, 3, PieceCatalog.Flavor.CHILI), "set_cell succeeds in bounds")
	t.assert_eq(board.get_cell(2, 3), PieceCatalog.Flavor.CHILI, "get_cell reads back Chili flavor")
	t.assert_false(board.is_cell_empty(2, 3), "Occupied cell is not empty")
	t.assert_eq(board.get_occupied_count(), 1, "Occupied count increments to 1")
	t.assert_false(board.set_cell(9, 9, PieceCatalog.Flavor.BROTH), "set_cell rejects out-of-bounds")
	t.assert_eq(board.get_cell(9, 9), -1, "get_cell returns -1 out-of-bounds")

	var row_vals: PackedInt32Array = board.get_row_values(2)
	var col_vals: PackedInt32Array = board.get_col_values(3)
	t.assert_eq(row_vals.size(), 8, "Row slice has length 8")
	t.assert_eq(row_vals[3], PieceCatalog.Flavor.CHILI, "Row slice reflects placed cell")
	t.assert_eq(col_vals[2], PieceCatalog.Flavor.CHILI, "Col slice reflects placed cell")

	# Frozen & bonus hooks (Phase 4 readiness)
	t.assert_true(board.set_cell_frozen(4, 4, true), "set_cell_frozen succeeds in bounds")
	t.assert_true(board.is_cell_frozen(4, 4), "Frozen flag reads back true")
	t.assert_false(board.is_cell_empty(4, 4), "Frozen empty cell reports non-empty for placement")
	t.assert_true(board.set_cell_bonus(5, 5, true), "set_cell_bonus succeeds in bounds")
	t.assert_true(board.is_cell_bonus(5, 5), "Bonus flag reads back true")

	# Deep clone isolation
	var copy: BoardState = board.clone()
	copy.set_cell(0, 0, PieceCatalog.Flavor.EGG)
	t.assert_eq(board.get_cell(0, 0), BoardState.EMPTY_CELL, "Clone mutation does not affect original")
	t.assert_eq(copy.get_cell(2, 3), PieceCatalog.Flavor.CHILI, "Clone preserves original cells")

	board.clear_board()
	t.assert_eq(board.get_occupied_count(), 0, "clear_board resets occupied count to 0")
	t.assert_false(board.is_cell_frozen(4, 4), "clear_board clears frozen flags")
	t.assert_false(board.is_cell_bonus(5, 5), "clear_board clears bonus flags")


static func _test_piece_catalog(t: RefCounted) -> void:
	t.assert_eq(PieceCatalog.FLAVOR_IDS.size(), 6, "Exactly 6 flavor tags are defined")
	t.assert_true(PieceCatalog.is_valid_flavor(PieceCatalog.Flavor.BROTH), "Broth is valid flavor")
	t.assert_true(PieceCatalog.is_valid_flavor(PieceCatalog.Flavor.EGG), "Egg is valid flavor")
	t.assert_false(PieceCatalog.is_valid_flavor(0), "Flavor 0 (NONE) is not a playable flavor")
	t.assert_false(PieceCatalog.is_valid_flavor(7), "Flavor 7 is out of range")
	t.assert_eq(PieceCatalog.get_flavor_name(PieceCatalog.Flavor.NARUTO), "Naruto", "Naruto flavor name matches")

	var shape_ids: PackedStringArray = PieceCatalog.get_all_shape_ids()
	t.assert_eq(shape_ids.size(), 18, "Catalog defines 18 canonical shapes")

	var all_normalized: bool = true
	var all_unique_cells: bool = true
	var all_positive_weight: bool = true
	for shape_id: String in shape_ids:
		var cells: Array[Vector2i] = PieceCatalog.get_shape_cells(shape_id)
		var min_x: int = 999
		var min_y: int = 999
		var seen: Dictionary = {}
		for c: Vector2i in cells:
			min_x = mini(min_x, c.x)
			min_y = mini(min_y, c.y)
			if seen.has(c):
				all_unique_cells = false
			seen[c] = true
		if cells.is_empty() or min_x != 0 or min_y != 0:
			all_normalized = false
		if PieceCatalog.get_shape_weight(shape_id) <= 0.0:
			all_positive_weight = false

	t.assert_true(all_normalized, "All 18 shapes are non-empty and origin-normalized (min x=0, y=0)")
	t.assert_true(all_unique_cells, "No shape contains duplicate cell coordinates")
	t.assert_true(all_positive_weight, "All shapes have positive dealing weights")

	var piece: Dictionary = PieceCatalog.create_piece("square_2x2", PieceCatalog.Flavor.TEMPURA)
	t.assert_eq(str(piece.get("shape_id", "")), "square_2x2", "create_piece preserves shape_id")
	t.assert_eq(int(piece.get("flavor", 0)), PieceCatalog.Flavor.TEMPURA, "create_piece preserves flavor")
	t.assert_eq(piece.get("size", Vector2i.ZERO), Vector2i(2, 2), "square_2x2 bounds are (2,2)")
	t.assert_true(PieceCatalog.create_piece("nonexistent", PieceCatalog.Flavor.BROTH).is_empty(), "Invalid shape returns empty dict")
	t.assert_true(PieceCatalog.create_piece("dot_1x1", 0).is_empty(), "Invalid flavor returns empty dict")


static func _test_core_purity(t: RefCounted) -> void:
	for path: String in CORE_FILES:
		var src: String = FileAccess.get_file_as_string(path)
		t.assert_true(src.contains("extends RefCounted"), "%s extends RefCounted (D-008)" % path)
		t.assert_false(src.contains("extends Node"), "%s has no Node inheritance (D-008)" % path)
		t.assert_false(src.contains("res://src/scenes/"), "%s has no scene dependencies (D-008)" % path)
