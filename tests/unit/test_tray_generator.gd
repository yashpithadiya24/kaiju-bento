class_name TestTrayGenerator
extends RefCounted

const CORE_FILES: Array[String] = [
	"res://src/core/tray_generator.gd",
]


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 1.3 — TrayGenerator Anti-Softlock & Dead-Board Check")
	_test_basic_deal_and_determinism(t)
	_test_anti_softlock_tight_board(t)
	_test_dead_board_detection(t)
	_test_flavor_filter_and_purity(t)


static func _test_basic_deal_and_determinism(t: RefCounted) -> void:
	var board: BoardState = BoardState.new()
	var gen_a: TrayGenerator = TrayGenerator.new(4242)
	var gen_b: TrayGenerator = TrayGenerator.new(4242)

	var tray_a: Array[Dictionary] = gen_a.deal_tray(board)
	var tray_b: Array[Dictionary] = gen_b.deal_tray(board)

	t.assert_eq(tray_a.size(), 3, "deal_tray returns exactly 3 pieces")
	t.assert_true(TrayGenerator.has_remaining_pieces(tray_a), "Fresh tray has remaining pieces")
	t.assert_false(TrayGenerator.is_game_over(board, tray_a), "Fresh tray on empty board is not game over")
	t.assert_eq(TrayGenerator.count_placeable_in_tray(board, tray_a), 3, "All 3 pieces fit on empty board")

	var all_valid: bool = true
	var deterministic: bool = true
	for i: int in range(3):
		var pa: Dictionary = tray_a[i]
		var pb: Dictionary = tray_b[i]
		if not PieceCatalog.has_shape(str(pa.get("shape_id", ""))):
			all_valid = false
		if not PieceCatalog.is_valid_flavor(int(pa.get("flavor", 0))):
			all_valid = false
		if pa.get("shape_id") != pb.get("shape_id") or pa.get("flavor") != pb.get("flavor"):
			deterministic = false

	t.assert_true(all_valid, "All dealt pieces have valid shape IDs and flavors")
	t.assert_true(deterministic, "Same RNG seed deals identical tray deterministically")


static func _test_anti_softlock_tight_board(t: RefCounted) -> void:
	# Fill 63 of 64 cells; only (4,4) is open so only dot_1x1 can fit
	var board: BoardState = BoardState.new()
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if r != 4 or c != 4:
				board.set_cell(r, c, PieceCatalog.Flavor.BROTH)

	var all_playable: bool = true
	for trial: int in range(20):
		var gen: TrayGenerator = TrayGenerator.new(1000 + trial)
		var tray: Array[Dictionary] = gen.deal_tray(board)
		if TrayGenerator.is_game_over(board, tray) or TrayGenerator.count_placeable_in_tray(board, tray) < 1:
			all_playable = false
			break

	t.assert_true(all_playable, "Anti-softlock guarantees >=1 placeable piece across 20 trials on 1-cell-open board")

	# Checkerboard + 1 adjacent pair (only dot_1x1 and line_2h fit)
	var board2: BoardState = BoardState.new()
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if (r + c) % 2 == 0:
				board2.set_cell(r, c, PieceCatalog.Flavor.TEMPURA)
	board2.set_cell(0, 0, BoardState.EMPTY_CELL)
	var gen2: TrayGenerator = TrayGenerator.new(9001)
	var tray2: Array[Dictionary] = gen2.deal_tray(board2)
	t.assert_false(TrayGenerator.is_game_over(board2, tray2), "Anti-softlock guarantees playable tray on tight 2-cell board")


static func _test_dead_board_detection(t: RefCounted) -> void:
	# Completely full board (64/64)
	var full_board: BoardState = BoardState.new()
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			full_board.set_cell(r, c, PieceCatalog.Flavor.EGG)

	var gen: TrayGenerator = TrayGenerator.new(77)
	var full_tray: Array[Dictionary] = gen.deal_tray(full_board)
	t.assert_eq(full_tray.size(), 3, "deal_tray still returns 3 pieces on full board")
	t.assert_true(TrayGenerator.is_game_over(full_board, full_tray), "Full board with remaining pieces triggers game over")
	t.assert_eq(TrayGenerator.count_placeable_in_tray(full_board, full_tray), 0, "Full board has 0 placeable pieces")

	# Checkerboard: square_2x2 and line_2h fail, dot_1x1 succeeds
	var checker: BoardState = BoardState.new()
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if (r + c) % 2 == 0:
				checker.set_cell(r, c, PieceCatalog.Flavor.CHIVE)

	var dead_tray: Array[Dictionary] = [
		PieceCatalog.create_piece("square_2x2", PieceCatalog.Flavor.BROTH),
		PieceCatalog.create_piece("line_2h", PieceCatalog.Flavor.CHILI),
		{},
	]
	t.assert_true(TrayGenerator.is_game_over(checker, dead_tray), "Dead tray on checkerboard triggers game over")

	var live_tray: Array[Dictionary] = [
		PieceCatalog.create_piece("square_2x2", PieceCatalog.Flavor.BROTH),
		{},
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.NARUTO),
	]
	t.assert_false(TrayGenerator.is_game_over(checker, live_tray), "Tray with 1 placeable dot_1x1 is not game over")
	t.assert_eq(TrayGenerator.count_placeable_in_tray(checker, live_tray), 1, "Live tray reports 1 placeable piece")

	var empty_tray: Array[Dictionary] = [{}, {}, {}]
	t.assert_false(TrayGenerator.has_remaining_pieces(empty_tray), "All-empty tray has no remaining pieces")
	t.assert_false(TrayGenerator.is_game_over(checker, empty_tray), "All-empty tray needs re-deal, not game over")


static func _test_flavor_filter_and_purity(t: RefCounted) -> void:
	var board: BoardState = BoardState.new()
	var gen: TrayGenerator = TrayGenerator.new(555)
	var allowed: Array[int] = [PieceCatalog.Flavor.CHILI, PieceCatalog.Flavor.BROTH]
	var tray: Array[Dictionary] = gen.deal_tray(board, allowed)
	var only_allowed: bool = true
	for piece: Dictionary in tray:
		if not allowed.has(int(piece["flavor"])):
			only_allowed = false
	t.assert_true(only_allowed, "deal_tray respects allowed_flavors filter")

	for path: String in CORE_FILES:
		var src: String = FileAccess.get_file_as_string(path)
		t.assert_true(src.contains("extends RefCounted"), "%s extends RefCounted (D-008)" % path)
		t.assert_false(src.contains("extends Node"), "%s has no Node inheritance (D-008)" % path)
		t.assert_false(src.contains("res://src/scenes/"), "%s has no scene dependencies (D-008)" % path)
