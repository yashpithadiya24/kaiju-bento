class_name TestCombatEventBus
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 3.3 — Grid-to-Combat Event Bus & Parabolic Mortars")
	_test_ramen_projectile_volley(t)
	_test_combat_bus_end_to_end(t)


static func _test_ramen_projectile_volley(t: RefCounted) -> void:
	var layer: RamenProjectileLayer = RamenProjectileLayer.new()
	var count: int = layer.launch_volley(Vector2(180.0, 420.0), Vector2(760.0, 400.0), 305, 2, PieceCatalog.Flavor.CHILI)
	t.assert_eq(count, 2, "2-line clear launches 2 ramen-bowl mortars")
	t.assert_eq(layer.get_active_projectile_count(), 2, "2 projectiles active immediately after launch")

	var mid_impacts: Array[Dictionary] = layer.step_projectiles(0.20)
	t.assert_eq(mid_impacts.size(), 0, "Projectiles remain mid-flight at 0.20s")

	var late_impacts: Array[Dictionary] = layer.step_projectiles(0.60)
	t.assert_eq(late_impacts.size(), 2, "Both bowls land after flight duration + stagger")
	t.assert_eq(layer.get_active_projectile_count(), 0, "Active projectiles drop to 0 after landing")
	t.assert_true(layer.get_active_splash_count() >= 1, "Impact spawns broth splash burst")

	var sum_fp: int = 0
	for imp: Dictionary in late_impacts:
		sum_fp += int(imp["firepower"])
	t.assert_eq(sum_fp, 305, "Volley split preserves exact total firepower (305)")
	layer.free()


static func _test_combat_bus_end_to_end(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	var gv: BentoGridView = main_node.get("grid_view") as BentoGridView
	var ctrl: BentoDragController = main_node.get("drag_controller") as BentoDragController
	var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus

	t.assert_true(bus != null, "Main mounts CombatEventBus")
	t.assert_true(hv.projectiles != null, "HighwayViewport mounts RamenProjectileLayer")

	gv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	gv.position = Vector2(100.0, 800.0)
	gv.size = Vector2(760.0, 760.0)
	hv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hv.size = Vector2(1080.0, 768.0)

	# Track state change signals
	var emitted_states: Array[int] = []
	bus.stage_state_changed.connect(func(s: int) -> void: emitted_states.append(s))

	# Clear row 0 with Chili dot -> recoil + mortar launch
	sim.tray[0] = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.CHILI)
	for c: int in range(7):
		sim.board.set_cell(0, c, PieceCatalog.Flavor.CHILI)
	main_node.call("refresh_bento_views")

	var pos_clear: Vector2 = gv.global_position + gv.get_cell_rect(0, 7).get_center() - Vector2(0.0, BentoDragController.THUMB_OFFSET_Y)
	ctrl.begin_drag(0, pos_clear)
	ctrl.end_drag(pos_clear)

	t.assert_true(hv.truck.get_recoil_offset() > 0.0, "Line clear triggers truck cannon recoil")
	t.assert_eq(hv.projectiles.get_active_projectile_count(), 1, "Single line clear launches 1 ramen bowl")

	# Step projectile to impact -> Kaiju chews + HUD fullness updates
	hv.projectiles.step_projectiles(0.6)
	t.assert_eq(hv.kaiju.get_expression(), KaijuActor.KaijuExpression.CHEWING, "Bowl impact triggers Kaiju CHEWING expression")
	t.assert_true(hv.hud_bar.get_fullness_ratio() > 0.0, "Bowl impact updates ChaseHudBar fullness")

	# Live chase tick reduces distance
	var dist_before: float = sim.distance
	bus.step_combat(2.0)
	t.assert_true(sim.distance < dist_before, "CombatEventBus.step_combat advances Kaiju chase")

	# Winning shot triggers STARRY_EYED and emits VICTORY on impact
	sim.fullness = sim.target_fullness - 50.0
	sim.tray[1] = PieceCatalog.create_piece("dot_1x1", PieceCatalog.Flavor.BROTH)
	for c: int in range(7):
		sim.board.set_cell(1, c, PieceCatalog.Flavor.BROTH)
	main_node.call("refresh_bento_views")
	var pos_win: Vector2 = gv.global_position + gv.get_cell_rect(1, 7).get_center() - Vector2(0.0, BentoDragController.THUMB_OFFSET_Y)
	ctrl.begin_drag(1, pos_win)
	ctrl.end_drag(pos_win)
	hv.projectiles.step_projectiles(0.6)

	t.assert_eq(hv.kaiju.get_expression(), KaijuActor.KaijuExpression.STARRY_EYED, "Winning impact triggers STARRY_EYED")
	t.assert_true(emitted_states.has(StageSimulator.RunState.VICTORY), "Victory emits stage_state_changed(VICTORY)")

	main_node.free()
