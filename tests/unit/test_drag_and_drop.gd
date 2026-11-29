class_name TestDragAndDrop
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 2.2 — Mobile Drag & Drop, Thumb Offset & Magnetic Snap")
	_test_thumb_offset_and_snapping(t)
	_test_drag_controller_lifecycle(t)


static func _test_thumb_offset_and_snapping(t: RefCounted) -> void:
	t.assert_eq(BentoDragController.THUMB_OFFSET_Y, -120.0, "Thumb offset is locked to -120px")

	var board: BoardState = BoardState.new()
	var gv: BentoGridView = BentoGridView.new()
	gv.size = Vector2(760.0, 760.0)
	gv.set_board(board)

	var dot: Dictionary = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI)
	var center_3_4: Vector2 = gv.get_cell_rect(3, 4).get_center()
	var exact: Dictionary = BentoDragController.compute_snapped_origin(board, gv, dot, center_3_4)
	t.assert_true(bool(exact["found"]), "Exact center finds snap target")
	t.assert_true(bool(exact["valid"]), "Exact open cell snap is valid")
	t.assert_eq(int(exact["row"]), 3, "Exact snap row is 3")
	t.assert_eq(int(exact["col"]), 4, "Exact snap col is 4")

	# Magnetic snap: block (3,4), hover slightly right of center toward open (3,5)
	board.set_cell(3, 4, PieceCatalog.Flavor.BROTH)
	var nudged: Vector2 = center_3_4 + Vector2(gv.get_cell_size() * 0.38, 0.0)
	var mag: Dictionary = BentoDragController.compute_snapped_origin(board, gv, dot, nudged)
	t.assert_true(bool(mag["valid"]), "Magnetic snap shifts onto adjacent open cell")
	t.assert_eq(int(mag["row"]), 3, "Magnetic snap row stays 3")
	t.assert_eq(int(mag["col"]), 5, "Magnetic snap col shifts to open cell 5")

	# Blocked 3x3 area around (3,4) -> invalid ghost
	for dr: int in range(-1, 2):
		for dc: int in range(-1, 2):
			board.set_cell(3 + dr, 4 + dc, PieceCatalog.Flavor.EGG)
	var blocked: Dictionary = BentoDragController.compute_snapped_origin(board, gv, dot, center_3_4)
	t.assert_true(bool(blocked["found"]), "Blocked cell still reports found=true for red ghost")
	t.assert_false(bool(blocked["valid"]), "Blocked neighborhood reports valid=false")

	# Far outside board (e.g., over tray) -> cancel
	var outside: Dictionary = BentoDragController.compute_snapped_origin(board, gv, dot, Vector2(300.0, 1400.0))
	t.assert_false(bool(outside["found"]), "Dragging outside grid clears ghost (cancel zone)")

	gv.free()


static func _test_drag_controller_lifecycle(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	var gv: BentoGridView = main_node.get("grid_view") as BentoGridView
	var tvs: Array = main_node.get("tray_views") as Array
	var ctrl: BentoDragController = main_node.get("drag_controller") as BentoDragController
	var preview: DragPreview = main_node.get("drag_preview") as DragPreview

	t.assert_true(ctrl != null, "Main mounts BentoDragController")
	t.assert_true(preview != null, "Main mounts DragPreview")

	# Give deterministic geometry and tray for headless drag test
	gv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	gv.position = Vector2(100.0, 800.0)
	gv.size = Vector2(760.0, 760.0)
	sim.tray[0] = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI)
	main_node.call("refresh_bento_views")

	# Fill row 2 cols 0..6 so dropping dot at (2,7) clears row 2
	for c: int in range(7):
		sim.board.set_cell(2, c, PieceCatalog.Flavor.CHILI)

	# Pointer must be +120px below target cell center because THUMB_OFFSET_Y = -120
	var target_global: Vector2 = gv.global_position + gv.get_cell_rect(2, 7).get_center()
	var finger_pos: Vector2 = target_global - Vector2(0.0, BentoDragController.THUMB_OFFSET_Y)

	t.assert_true(ctrl.begin_drag(0, finger_pos), "begin_drag succeeds on populated slot 0")
	t.assert_true(ctrl.is_dragging(), "Controller reports is_dragging=true")
	t.assert_true(preview.is_active(), "DragPreview activates during drag")
	t.assert_true((tvs[0] as TraySlotView).is_dimmed(), "Tray slot 0 dims while dragged")

	var drop_res: Dictionary = ctrl.end_drag(finger_pos)
	t.assert_true(bool(drop_res.get("placed", false)), "Dropping at thumb-offset position places piece")
	t.assert_eq(int(drop_res.get("lines_cleared", 0)), 1, "Dropping at (2,7) clears row 2")
	t.assert_false(ctrl.is_dragging(), "Controller resets dragging state after drop")
	t.assert_false(preview.is_active(), "DragPreview hides after drop")
	t.assert_false((tvs[0] as TraySlotView).has_piece(), "Tray slot 0 empties after valid placement")

	# Drag slot 1 outside grid -> cancel without placing
	var occupied_before: int = sim.board.get_occupied_count()
	t.assert_true(ctrl.begin_drag(1, Vector2(400.0, 1800.0)), "begin_drag succeeds on slot 1")
	var cancel_res: Dictionary = ctrl.end_drag(Vector2(400.0, 2600.0))
	t.assert_false(bool(cancel_res.get("placed", false)), "Dropping outside grid cancels placement")
	t.assert_eq(sim.board.get_occupied_count(), occupied_before, "Cancelled drag leaves board unchanged")

	main_node.free()
