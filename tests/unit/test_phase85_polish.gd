class_name TestPhase85Polish
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 8.5 — Playtest Balance, Icon HUD, PC Loader & Keyboard Guide")
	_test_rebalance(t)
	_test_booster_hud_and_ad_cleanup(t)
	_test_icon_hud_loader_and_pc_guide(t)


static func _test_rebalance(t: RefCounted) -> void:
	t.assert_eq(int(StoreCatalog.get_booster_info("tray_reroll")["cost"]), 100, "Tray Reroll costs 100")
	t.assert_eq(int(StoreCatalog.get_booster_info("mega_bowl")["cost"]), 150, "Mega Bowl costs 150")
	t.assert_eq(int(StoreCatalog.get_booster_info("turbo_freeze")["cost"]), 125, "Turbo Freeze costs 125")
	t.assert_eq(int(StageCatalog.get_stage(1)["coin_reward"]), 80, "Stage 1 coin reward rebalanced to 80")

	var sim: StageSimulator = StageSimulator.new(1, 55)
	var mega: Dictionary = sim.apply_booster("mega_bowl")
	t.assert_eq(int(mega.get("total_firepower", 0)), 160, "Mega Bowl deals 160 base FP")
	var freeze: Dictionary = sim.apply_booster("turbo_freeze")
	t.assert_eq(float(freeze.get("duration", 0.0)), 4.5, "Turbo Freeze lasts 4.5s")


static func _test_booster_hud_and_ad_cleanup(t: RefCounted) -> void:
	var sess: CampaignSession = CampaignSession.new()
	var bar: BoosterHudBar = BoosterHudBar.new()
	bar.refresh_counts(sess)

	var clicked: Array[String] = []
	var ad_clicked: Array[String] = []
	bar.booster_clicked.connect(func(id: String) -> void: clicked.append(id))
	bar.booster_ad_clicked.connect(func(id: String) -> void: ad_clicked.append(id))

	bar.get_button("tray_reroll").pressed.emit()
	bar.get_button("mega_bowl").pressed.emit()
	t.assert_eq(clicked, ["tray_reroll"], "Owned booster emits booster_clicked")
	t.assert_eq(ad_clicked, ["mega_bowl"], "Empty booster emits booster_ad_clicked")
	bar.free()

	var overlay: GameFlowOverlay = GameFlowOverlay.new()
	overlay.show_garage(sess, "boosters")
	var store_has_ad: bool = false
	for child: Node in overlay.find_children("*", "Button", true, false):
		if (child as Button).text.contains("WATCH AD"):
			store_has_ad = true
	t.assert_false(store_has_ad, "Store Boosters tab has zero WATCH AD buttons")

	sess.coins = 500
	overlay.show_defeat(1, StageSimulator.RunState.DEFEAT_CAUGHT, true, sess, 0.2)
	var defeat_has_coin_refresh: bool = false
	for child: Node in overlay.find_children("*", "Button", true, false):
		if (child as Button).text.contains("COINS"):
			defeat_has_coin_refresh = true
	t.assert_false(defeat_has_coin_refresh, "Defeat modal has zero coin-refresh buttons")
	overlay.free()


static func _test_icon_hud_loader_and_pc_guide(t: RefCounted) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	t.assert_eq(cfg.load("res://project.godot"), OK, "project.godot loads cleanly")
	t.assert_false(bool(cfg.get_value("application", "boot_splash/fullsize", true)), "project.godot sets boot_splash/fullsize = false")

	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
	t.assert_eq(hv.pause_button.text, "", "Pause button is icon-only (empty text)")
	t.assert_eq(hv.mute_button.text, "", "Mute button is icon-only (empty text)")
	t.assert_false(hv.is_muted_display(), "Mute icon display starts unmuted")
	hv.set_muted_display(true)
	t.assert_true(hv.is_muted_display(), "is_muted_display() reflects muted state")

	var root_split: BoxContainer = main_node.get_node("SafeAreaMargin/RootSplit") as BoxContainer
	var pc_hint: Control = main_node.get_node("SafeAreaMargin/RootSplit/BottomBentoPanel/BentoMargin/BentoLayout/PcControlsHint") as Control
	var fc: ViewportFrameController = main_node.get("frame_controller") as ViewportFrameController
	if fc == null:
		fc = ViewportFrameController.new()
		main_node.add_child(fc)

	fc.apply_responsive_layout(root_split, main_node.get_node("SafeAreaMargin") as MarginContainer, {}, Vector2(1280.0, 720.0))
	t.assert_true(pc_hint.visible, "PcControlsHint is visible in PC landscape (1280x720)")
	fc.apply_responsive_layout(root_split, main_node.get_node("SafeAreaMargin") as MarginContainer, {}, Vector2(1080.0, 1920.0))
	t.assert_false(pc_hint.visible, "PcControlsHint is hidden in mobile portrait (1080x1920)")
	main_node.free()

	t.assert_eq(
		ViewportFrameController.get_target_content_scale_size(Vector2i(1216, 684)),
		Vector2i(1920, 1080),
		"16:9 PC iframe switches content_scale_size to 1920x1080"
	)
	t.assert_eq(
		ViewportFrameController.get_target_content_scale_size(Vector2i(1080, 1920)),
		Vector2i(1080, 1920),
		"9:16 mobile portrait keeps content_scale_size at 1080x1920"
	)
	t.assert_eq(
		str(ProjectSettings.get_setting("application/boot_splash/image", "")),
		"res://assets/sprites/ui/app_icon.png",
		"Boot splash uses square app_icon.png"
	)
	var cg_html: String = FileAccess.get_file_as_string("res://web/crazygames_head.html")
	t.assert_true(cg_html.contains("#status-splash") and cg_html.contains("radial-gradient"), "crazygames_head.html includes #status-splash & radial-gradient loader CSS")
