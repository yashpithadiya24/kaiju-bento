class_name TestKaijuActor
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 3.2 — Pursuing Kaiju Actor & Chase HUD")
	_test_kaiju_expressions(t)
	_test_chase_hud_bar(t)
	_test_viewport_distance_and_sync(t)


static func _test_kaiju_expressions(t: RefCounted) -> void:
	var kaiju: KaijuActor = KaijuActor.new()
	kaiju.size = Vector2(240.0, 240.0)
	t.assert_eq(kaiju.get_expression(), KaijuActor.KaijuExpression.HANGRY, "Kaiju starts in HANGRY state")

	kaiju.set_boss("frost_octozilla", "Frost Octo-Zilla")
	t.assert_eq(kaiju.boss_id, "frost_octozilla", "set_boss stores boss_id")

	kaiju.trigger_chew(0.8)
	t.assert_eq(kaiju.get_expression(), KaijuActor.KaijuExpression.CHEWING, "trigger_chew switches to CHEWING")
	kaiju.step_animation(0.4)
	t.assert_eq(kaiju.get_expression(), KaijuActor.KaijuExpression.CHEWING, "Kaiju stays CHEWING mid-timer")
	kaiju.step_animation(0.5)
	t.assert_eq(kaiju.get_expression(), KaijuActor.KaijuExpression.HANGRY, "Kaiju returns to HANGRY after chew expires")

	kaiju.trigger_starry_eyed()
	t.assert_eq(kaiju.get_expression(), KaijuActor.KaijuExpression.STARRY_EYED, "trigger_starry_eyed sets STARRY_EYED")
	kaiju.trigger_chew(0.5)
	t.assert_eq(kaiju.get_expression(), KaijuActor.KaijuExpression.STARRY_EYED, "STARRY_EYED stays locked on victory")

	var mouth: Vector2 = kaiju.get_mouth_target_global()
	t.assert_true(mouth.x > 0.0 and mouth.y > 0.0, "Mouth target returns valid coordinate")
	kaiju.free()


static func _test_chase_hud_bar(t: RefCounted) -> void:
	var hud: ChaseHudBar = ChaseHudBar.new()
	hud.update_status("Noodle Rex", 1, 300.0, 600.0, 60.0, 120.0)
	t.assert_eq(hud.get_fullness_ratio(), 0.5, "HUD computes 0.5 fullness ratio")
	t.assert_eq(hud.get_distance_ratio(), 0.5, "HUD computes 0.5 distance ratio")
	t.assert_false(hud.is_danger_zone(), "0.5 distance is not danger zone")

	hud.update_status("Magma Dragon", 6, 1200.0, 2400.0, 24.0, 120.0)
	t.assert_true(hud.is_danger_zone(), "0.20 distance triggers danger zone (<0.25)")
	hud.free()


static func _test_viewport_distance_and_sync(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 3)

	var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	hv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hv.size = Vector2(1080.0, 768.0)

	t.assert_true(hv.kaiju != null, "HighwayViewport mounts KaijuActor")
	t.assert_true(hv.hud_bar != null, "HighwayViewport mounts ChaseHudBar")
	t.assert_eq(hv.kaiju.boss_id, "frost_octozilla", "Stage 3 syncs Frost Octo-Zilla onto KaijuActor")

	hv.set_distance_ratio(1.0)
	var x_far: float = hv.get_kaiju_x()
	hv.set_distance_ratio(0.1)
	var x_close: float = hv.get_kaiju_x()
	t.assert_true(x_close < x_far, "Lowering distance ratio moves Kaiju closer to truck")

	sim.fullness = sim.target_fullness
	sim.state = StageSimulator.RunState.VICTORY
	hv.sync_from_simulator(sim)
	t.assert_eq(hv.kaiju.get_expression(), KaijuActor.KaijuExpression.STARRY_EYED, "Victory sync triggers STARRY_EYED expression")
	t.assert_eq(hv.hud_bar.get_fullness_ratio(), 1.0, "Victory sync fills HUD fullness bar to 1.0")

	main_node.free()
