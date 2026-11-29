class_name TestClearFeedback
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 2.3 — Clear Feedback, Floating Labels & Tray Slide-In")
	_test_banner_formatting(t)
	_test_feedback_layer_lifecycle(t)
	_test_tray_slide_animation(t)
	_test_main_clear_and_refill_feedback(t)


static func _test_banner_formatting(t: RefCounted) -> void:
	t.assert_eq(BentoFeedbackLayer.format_clear_banner({"total_firepower": 0}), "", "Zero firepower yields empty banner")
	t.assert_eq(
		BentoFeedbackLayer.format_clear_banner({"total_firepower": 100, "lines_cleared": 1, "new_streak": 1, "same_flavor_lines": 0}),
		"+100 FP",
		"Single mixed clear formats cleanly"
	)
	var combo_txt: String = BentoFeedbackLayer.format_clear_banner({
		"total_firepower": 450,
		"lines_cleared": 2,
		"new_streak": 3,
		"same_flavor_lines": 1,
	})
	t.assert_true(combo_txt.contains("+450 FP"), "Combo banner includes firepower")
	t.assert_true(combo_txt.contains("2x CLEAR!"), "Combo banner includes multi-line count")
	t.assert_true(combo_txt.contains("STREAK x3"), "Combo banner includes streak")
	t.assert_true(combo_txt.contains("PURE FLAVOR!"), "Combo banner includes pure flavor tag")


static func _test_feedback_layer_lifecycle(t: RefCounted) -> void:
	var layer: BentoFeedbackLayer = BentoFeedbackLayer.new()
	var gv: BentoGridView = BentoGridView.new()
	gv.size = Vector2(760.0, 760.0)

	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	var flavors: Dictionary = {Vector2i(0, 0): PieceCatalog.Flavor.CHILI}
	layer.spawn_clear_pop(cells, flavors, gv)
	layer.spawn_floating_label("+150 FP", Vector2(400.0, 900.0))

	t.assert_eq(layer.get_active_pop_count(), 3, "spawn_clear_pop queues 3 cell pops")
	t.assert_eq(layer.get_active_label_count(), 1, "spawn_floating_label queues 1 label")

	layer.step_effects(0.12)
	t.assert_eq(layer.get_active_pop_count(), 3, "Pops stay active mid-animation (0.12s)")
	t.assert_eq(layer.get_active_label_count(), 1, "Label stays active mid-animation (0.12s)")

	layer.step_effects(0.20)
	t.assert_eq(layer.get_active_pop_count(), 0, "Pops expire cleanly after POP_DURATION")
	t.assert_eq(layer.get_active_label_count(), 1, "Label still active at 0.32s")

	layer.step_effects(0.50)
	t.assert_eq(layer.get_active_label_count(), 0, "Label expires cleanly after LABEL_DURATION")

	gv.free()
	layer.free()


static func _test_tray_slide_animation(t: RefCounted) -> void:
	var sv: TraySlotView = TraySlotView.new()
	sv.play_slide_in(0.05)
	t.assert_true(sv.is_animating_slide(), "play_slide_in activates slide animation")
	t.assert_eq(sv.get_slide_offset_y(), TraySlotView.SLIDE_START_OFFSET_Y, "Slide starts at bottom offset")

	sv.step_animation(0.03)
	t.assert_eq(sv.get_slide_offset_y(), TraySlotView.SLIDE_START_OFFSET_Y, "Slide waits during stagger delay")

	sv.step_animation(0.12)
	t.assert_true(sv.get_slide_offset_y() < TraySlotView.SLIDE_START_OFFSET_Y and sv.get_slide_offset_y() > 0.0, "Slide eases upward mid-animation")

	sv.step_animation(0.30)
	t.assert_false(sv.is_animating_slide(), "Slide completes cleanly")
	t.assert_eq(sv.get_slide_offset_y(), 0.0, "Slide settles at offset 0.0")
	sv.free()


static func _test_main_clear_and_refill_feedback(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	var gv: BentoGridView = main_node.get("grid_view") as BentoGridView
	var tvs: Array = main_node.get("tray_views") as Array
	var ctrl: BentoDragController = main_node.get("drag_controller") as BentoDragController
	var layer: BentoFeedbackLayer = main_node.get("feedback_layer") as BentoFeedbackLayer

	t.assert_true(layer != null, "Main mounts BentoFeedbackLayer")
	gv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	gv.position = Vector2(100.0, 800.0)
	gv.size = Vector2(760.0, 760.0)

	sim.tray = [
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI),
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.BROTH),
		PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.EGG),
	]
	main_node.call("refresh_bento_views")

	# Prepare row 4 cols 0..6 so slot 0 clears row 4
	for c: int in range(7):
		sim.board.set_cell(4, c, PieceCatalog.Flavor.CHILI)

	var pos_clear: Vector2 = gv.global_position + gv.get_cell_rect(4, 7).get_center() - Vector2(0.0, BentoDragController.THUMB_OFFSET_Y)
	ctrl.begin_drag(0, pos_clear)
	ctrl.end_drag(pos_clear)

	t.assert_eq(layer.get_active_pop_count(), 8, "Row clear spawns 8 pop-shrink tile animations")
	t.assert_eq(layer.get_active_label_count(), 1, "Row clear spawns floating combo/score label")

	# Place remaining 2 pieces to trigger tray refill + staggered slide-in
	var pos2: Vector2 = gv.global_position + gv.get_cell_rect(0, 0).get_center() - Vector2(0.0, BentoDragController.THUMB_OFFSET_Y)
	ctrl.begin_drag(1, pos2)
	ctrl.end_drag(pos2)

	var pos3: Vector2 = gv.global_position + gv.get_cell_rect(0, 1).get_center() - Vector2(0.0, BentoDragController.THUMB_OFFSET_Y)
	ctrl.begin_drag(2, pos3)
	var refill_res: Dictionary = ctrl.end_drag(pos3)

	t.assert_true(bool(refill_res.get("tray_refilled", false)), "Placing 3rd piece triggers tray refill")
	t.assert_true((tvs[0] as TraySlotView).is_animating_slide(), "Tray slot 0 starts slide-in on refill")
	t.assert_true((tvs[2] as TraySlotView).is_animating_slide(), "Tray slot 2 starts staggered slide-in on refill")

	main_node.free()
