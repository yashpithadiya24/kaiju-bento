class_name TestBentoRenderer
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 2.1 — Procedural Grid & Tray Renderer")
	_test_flavor_palette(t)
	_test_grid_view_geometry(t)
	_test_tray_slot_view(t)
	_test_main_bento_mounting(t)


static func _test_flavor_palette(t: RefCounted) -> void:
	var expected_emblems: Array[String] = ["wave", "bolt", "star", "flame", "spiral", "oval"]
	var seen_colors: Dictionary = {}
	for i: int in range(PieceCatalog.FLAVOR_IDS.size()):
		var flv: int = PieceCatalog.FLAVOR_IDS[i]
		t.assert_eq(FlavorPalette.get_emblem_name(flv), expected_emblems[i], "Flavor %d emblem matches" % flv)
		seen_colors[FlavorPalette.get_flavor_color(flv)] = true
	t.assert_eq(seen_colors.size(), 6, "All 6 flavors have distinct colors")


static func _test_grid_view_geometry(t: RefCounted) -> void:
	var gv: BentoGridView = BentoGridView.new()
	gv.size = Vector2(760.0, 760.0)
	var board: BoardState = BoardState.new()
	gv.set_board(board)

	t.assert_eq(gv.get_board(), board, "BentoGridView stores bound BoardState")
	t.assert_true(gv.get_cell_size() > 60.0, "760px grid yields crisp >60px cell size")

	var r00: Rect2 = gv.get_cell_rect(0, 0)
	var r77: Rect2 = gv.get_cell_rect(7, 7)
	t.assert_true(r00.position.x >= 0.0 and r00.position.y >= 0.0, "Cell (0,0) rect is within bounds")
	t.assert_true(r77.end.x <= gv.size.x and r77.end.y <= gv.size.y, "Cell (7,7) rect fits inside grid")
	t.assert_eq(gv.local_pos_to_cell(r00.get_center()), Vector2i(0, 0), "Center of (0,0) maps back to (0,0)")
	t.assert_eq(gv.local_pos_to_cell(r77.get_center()), Vector2i(7, 7), "Center of (7,7) maps back to (7,7)")
	t.assert_eq(gv.local_pos_to_cell(Vector2(-10.0, -10.0)), Vector2i(-1, -1), "Out-of-bounds pos returns (-1,-1)")
	gv.free()


static func _test_tray_slot_view(t: RefCounted) -> void:
	var sv: TraySlotView = TraySlotView.new()
	sv.slot_index = 1
	t.assert_false(sv.has_piece(), "Fresh TraySlotView starts empty")
	var piece: Dictionary = PieceCatalog.create_piece("t_4_up", PieceCatalog.Flavor.NARUTO)
	sv.set_piece(piece)
	t.assert_true(sv.has_piece(), "TraySlotView reports has_piece after set_piece")
	t.assert_eq(str(sv.get_piece()["shape_id"]), "t_4_up", "TraySlotView stores piece shape_id")
	sv.set_dimmed(true)
	t.assert_true(sv.is_dimmed(), "TraySlotView dimmed toggle works")
	sv.set_piece({})
	t.assert_false(sv.has_piece(), "Clearing TraySlotView empties piece")
	sv.free()


static func _test_main_bento_mounting(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var gv: BentoGridView = main_node.get("grid_view") as BentoGridView
	var tvs: Array = main_node.get("tray_views") as Array
	var sim: StageSimulator = main_node.get("simulator") as StageSimulator

	t.assert_true(sim != null, "Main mounts StageSimulator")
	t.assert_true(gv != null, "Main mounts BentoGridView inside BentoGridPlaceholder")
	t.assert_eq(tvs.size(), 3, "Main mounts 3 TraySlotView instances")
	if tvs.size() == 3:
		var all_loaded: bool = true
		for sv: Variant in tvs:
			if not (sv as TraySlotView).has_piece():
				all_loaded = false
		t.assert_true(all_loaded, "All 3 TraySlotViews display initial dealt pieces")

	main_node.free()
