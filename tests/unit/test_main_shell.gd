class_name TestMainShell
extends RefCounted

const MAIN_SCENE_PATH := "res://src/scenes/Main.tscn"
const MAIN_SCRIPT := preload("res://src/scenes/main.gd")


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 0.2 — 40/60 Split Shell Scene & Safe Area")

	t.assert_eq(
		str(ProjectSettings.get_setting("application/run/main_scene")),
		MAIN_SCENE_PATH,
		"project.godot run/main_scene points to Main.tscn"
	)
	t.assert_true(
		ResourceLoader.exists(MAIN_SCENE_PATH),
		"Main.tscn exists"
	)

	var packed: PackedScene = load(MAIN_SCENE_PATH) as PackedScene
	t.assert_true(packed != null, "Main.tscn loads as PackedScene")
	if packed == null:
		return

	var main_node: Control = packed.instantiate() as Control
	t.assert_true(main_node != null, "Main.tscn instantiates as Control")
	if main_node == null:
		return

	var safe_margin: MarginContainer = main_node.get_node_or_null("SafeAreaMargin") as MarginContainer
	var top_panel: ColorRect = main_node.get_node_or_null("SafeAreaMargin/RootSplit/TopHighwayPanel") as ColorRect
	var bottom_panel: ColorRect = main_node.get_node_or_null("SafeAreaMargin/RootSplit/BottomBentoPanel") as ColorRect
	var grid_box: ColorRect = main_node.get_node_or_null(
		"SafeAreaMargin/RootSplit/BottomBentoPanel/BentoMargin/BentoLayout/GridAspect/BentoGridPlaceholder"
	) as ColorRect
	var tray_bar: HBoxContainer = main_node.get_node_or_null(
		"SafeAreaMargin/RootSplit/BottomBentoPanel/BentoMargin/BentoLayout/TrayBar"
	) as HBoxContainer

	t.assert_true(safe_margin != null, "SafeAreaMargin node exists")
	t.assert_true(top_panel != null, "TopHighwayPanel node exists")
	t.assert_true(bottom_panel != null, "BottomBentoPanel node exists")
	t.assert_true(grid_box != null, "BentoGridPlaceholder node exists")
	t.assert_true(tray_bar != null, "TrayBar node exists")

	if top_panel != null and bottom_panel != null:
		t.assert_eq(top_panel.size_flags_stretch_ratio, 4.0, "TopHighwayPanel stretch ratio is 4.0 (40%)")
		t.assert_eq(bottom_panel.size_flags_stretch_ratio, 6.0, "BottomBentoPanel stretch ratio is 6.0 (60%)")

	if tray_bar != null:
		t.assert_eq(tray_bar.get_child_count(), 3, "TrayBar has exactly 3 piece slots")

	# Safe-area margin math tests (deterministic in headless mode)
	var empty_margins: Dictionary = MAIN_SCRIPT.compute_safe_margins(Rect2i(), Vector2i(), Vector2(1080, 1920))
	t.assert_eq(int(empty_margins["top"]), 0, "Empty safe area yields 0 top margin")
	t.assert_eq(int(empty_margins["bottom"]), 0, "Empty safe area yields 0 bottom margin")

	# Tall 20:9 notched device (1080x2400 screen, 120px top notch, 60px bottom gesture bar) -> scaled to 1080x1920
	var notched: Dictionary = MAIN_SCRIPT.compute_safe_margins(
		Rect2i(0, 120, 1080, 2220),
		Vector2i(1080, 2400),
		Vector2(1080, 1920)
	)
	t.assert_eq(int(notched["top"]), 96, "Notched top safe margin scales cleanly to 96")
	t.assert_eq(int(notched["bottom"]), 48, "Notched bottom safe margin scales cleanly to 48")
	t.assert_eq(int(notched["left"]), 0, "Notched left safe margin is 0")
	t.assert_eq(int(notched["right"]), 0, "Notched right safe margin is 0")

	main_node.free()
