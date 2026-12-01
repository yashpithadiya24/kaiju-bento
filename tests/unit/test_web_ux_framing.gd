class_name TestWebUxFraming
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 7.2 — Desktop 16:9 Framing, Visual Onboarding & Mid-Chase Mute")
	_test_desktop_side_padding(t)
	_test_onboarding_and_hud_mute(t)


static func _test_desktop_side_padding(t: RefCounted) -> void:
	t.assert_eq(ViewportFrameController.compute_desktop_side_padding(Vector2(1080.0, 1920.0)), 0, "Portrait 9:16 has 0 side padding")
	t.assert_eq(ViewportFrameController.compute_desktop_side_padding(Vector2(1080.0, 2400.0)), 0, "Tall 20:9 phone has 0 side padding")

	var pad_1080p: int = ViewportFrameController.compute_desktop_side_padding(Vector2(1920.0, 1080.0))
	t.assert_true(pad_1080p > 600 and pad_1080p < 700, "1920x1080 desktop centers 9:16 playfield (~656px side art)")

	var pad_cg: int = ViewportFrameController.compute_desktop_side_padding(Vector2(1216.0, 684.0))
	t.assert_true(pad_cg > 400 and pad_cg < 450, "CrazyGames 1216x684 iframe centers playfield cleanly")

	var pad_small: int = ViewportFrameController.compute_desktop_side_padding(Vector2(907.0, 510.0))
	t.assert_true(pad_small > 290 and pad_small < 330, "CrazyGames 907x510 non-fullscreen iframe centers cleanly")


static func _test_onboarding_and_hud_mute(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var hint: OnboardingHintLayer = main_node.get("onboarding_hint") as OnboardingHintLayer
	var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
	var audio: AudioHapticsManager = main_node.get("audio_manager") as AudioHapticsManager

	t.assert_true(hint != null, "Main mounts OnboardingHintLayer")
	t.assert_true(hint.is_hint_active(), "Onboarding gesture hint activates on Stage 1")
	hint.step_hint(0.4)
	t.assert_true(hint.is_hint_active(), "Hint stays active before first move")

	main_node.call("_on_move_applied", {"placed": true, "lines_cleared": 0, "total_firepower": 0})
	t.assert_false(hint.is_hint_active(), "Hint dismisses permanently after first move")

	t.assert_true(hv.mute_button != null, "HighwayViewport mounts mid-gameplay mute button")
	t.assert_eq(hv.mute_button.text, "SFX ON", "Mute button displays SFX ON when unmuted")
	hv.mute_button_pressed.emit()
	t.assert_true(audio.is_muted(), "Mid-gameplay mute button mutes AudioHapticsManager")
	t.assert_eq(hv.mute_button.text, "MUTED", "Mute button updates label to MUTED")

	main_node.free()
