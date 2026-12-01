class_name TestPcAndQaPolish
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 8.1 — PC Landscape Layout, Keyboard Controls, Bold Font & QA Polish")
	_test_responsive_layout_and_font(t)
	_test_keyboard_controls(t)
	_test_pause_tutorial_and_head_html(t)


static func _test_responsive_layout_and_font(t: RefCounted) -> void:
	t.assert_true(FileAccess.file_exists("res://assets/fonts/arcade_bold.ttf"), "Bold arcade font bundled in assets/fonts/")
	t.assert_eq(
		str(ProjectSettings.get_setting("gui/theme/custom_font", "")),
		"res://assets/fonts/arcade_bold.ttf",
		"project.godot sets arcade_bold.ttf as default GUI font"
	)
	t.assert_true(ViewportFrameController.is_landscape_mode(Vector2(1920.0, 1080.0)), "1920x1080 triggers PC landscape mode")
	t.assert_true(ViewportFrameController.is_landscape_mode(Vector2(1216.0, 684.0)), "1216x684 triggers PC landscape mode")
	t.assert_false(ViewportFrameController.is_landscape_mode(Vector2(1080.0, 1920.0)), "1080x1920 stays portrait mobile mode")

	var split: BoxContainer = BoxContainer.new()
	split.vertical = true
	var fc: ViewportFrameController = ViewportFrameController.new()
	t.assert_true(fc.apply_responsive_layout(split, null, {}, Vector2(1280.0, 720.0)), "apply_responsive_layout switches to landscape")
	t.assert_false(split.vertical, "RootSplit becomes horizontal (side-by-side) in PC landscape mode")
	t.assert_false(fc.apply_responsive_layout(split, null, {}, Vector2(1080.0, 1920.0)), "apply_responsive_layout restores portrait")
	t.assert_true(split.vertical, "RootSplit restores vertical 40/60 in portrait mode")
	fc.free()
	split.free()


static func _test_keyboard_controls(t: RefCounted) -> void:
	var sim: StageSimulator = StageSimulator.new(1, 808)
	sim.tray[0] = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI)
	var gv: BentoGridView = BentoGridView.new()
	gv.set_board(sim.board)
	var kb: KeyboardBentoController = KeyboardBentoController.new()
	kb.bind(sim, gv)

	t.assert_true(kb.select_slot(0), "Keyboard selects Tray Slot 0")
	var pos: Vector2i = kb.move_cursor(1, 2)
	t.assert_eq(pos, Vector2i(5, 4), "Arrow/WASD moves cursor cleanly from center (3,3) -> (5,4)")
	var res: Dictionary = kb.confirm_place()
	t.assert_true(bool(res.get("placed", false)), "Space/Enter places piece via keyboard")
	t.assert_eq(sim.board.get_cell(4, 5), PieceCatalog.Flavor.CHILI, "Keyboard placement writes cell to board")
	kb.free()
	gv.free()


static func _test_pause_tutorial_and_head_html(t: RefCounted) -> void:
	var sess: CampaignSession = CampaignSession.new()
	t.assert_false(sess.tutorial_seen, "Fresh session starts with tutorial_seen=false")
	sess.tutorial_seen = true
	var sess2: CampaignSession = CampaignSession.new()
	sess2.from_dict(sess.to_dict())
	t.assert_true(sess2.tutorial_seen, "tutorial_seen persists through serialization")

	var html: String = FileAccess.get_file_as_string("res://web/crazygames_head.html")
	t.assert_true(html.contains("loadingStart"), "crazygames_head.html calls loadingStart()")
	t.assert_true(html.contains("visibilitychange"), "crazygames_head.html listens to browser tab visibilitychange")

	var overlay: GameFlowOverlay = GameFlowOverlay.new()
	overlay.show_pause()
	t.assert_eq(overlay.get_screen_state(), GameFlowOverlay.ScreenState.PAUSED, "GameFlowOverlay supports PAUSED state")
	overlay.free()
