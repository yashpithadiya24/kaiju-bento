class_name TestBossHazards
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 4.1 — 3 Bosses, Telegraphing & Hazard FX")
	_test_boss1_road_stomp_and_telegraph(t)
	_test_boss2_frost_lock_and_thaw(t)
	_test_boss3_magma_sprint_and_bonus(t)


static func _test_boss1_road_stomp_and_telegraph(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus
	var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
	var hc: BossHazardController = main_node.get("hazard_controller") as BossHazardController
	var layer: BentoFeedbackLayer = main_node.get("feedback_layer") as BentoFeedbackLayer

	t.assert_true(hc != null, "Main mounts BossHazardController")
	t.assert_false(sim.is_hazard_telegraphing(), "Stage 1 not telegraphing at 0s")

	bus.step_combat(16.0)
	hc.step_hazards(0.01)
	t.assert_true(sim.is_hazard_telegraphing(), "Stage 1 telegraphs 2s before 18s Road Stomp")
	t.assert_true(hv.hud_bar.is_hazard_warning_active(), "ChaseHudBar displays Road Stomp warning pill")

	bus.step_combat(2.5)
	t.assert_eq(hc.get_last_hazard_type(), "road_stomp", "Boss 1 triggers road_stomp hazard")
	t.assert_true(hc.is_tray_shaking(), "Road Stomp activates tray shake")
	t.assert_true(layer.get_active_label_count() >= 1, "Road Stomp spawns floating alert label")

	hc.step_hazards(0.6)
	t.assert_false(hc.is_tray_shaking(), "Tray shake settles cleanly after duration")
	main_node.free()


static func _test_boss2_frost_lock_and_thaw(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 3)

	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus
	var hc: BossHazardController = main_node.get("hazard_controller") as BossHazardController
	var layer: BentoFeedbackLayer = main_node.get("feedback_layer") as BentoFeedbackLayer

	bus.step_combat(15.5)
	t.assert_eq(hc.get_last_hazard_type(), "freeze_cell", "Boss 2 (Stage 3) triggers freeze_cell hazard")
	t.assert_true(layer.get_active_label_count() >= 1, "Frost Lock spawns floating alert label")

	var frozen_found: bool = false
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if sim.board.is_cell_frozen(r, c):
				frozen_found = true
	t.assert_true(frozen_found, "Frost Octo-Zilla freezes a cell on the live board")

	layer.clear_all()
	hc.on_move_applied({"thawed_cells": [Vector2i(2, 2)], "bonus_triggered": false})
	t.assert_eq(layer.get_active_label_count(), 1, "Thawing a cell spawns ICE THAWED feedback label")
	main_node.free()


static func _test_boss3_magma_sprint_and_bonus(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 5)

	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus
	var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
	var hc: BossHazardController = main_node.get("hazard_controller") as BossHazardController
	var layer: BentoFeedbackLayer = main_node.get("feedback_layer") as BentoFeedbackLayer

	bus.step_combat(14.5)
	t.assert_eq(hc.get_last_hazard_type(), "magma_sprint", "Boss 3 (Stage 5) triggers magma_sprint hazard")
	t.assert_true(sim.sprint_remaining > 0.0, "Magma Dragon activates sprint timer")
	t.assert_eq(hv.backdrop.speed_multiplier, 1.5, "Magma Sprint speeds up highway scrolling to 1.5x")

	layer.clear_all()
	hc.on_move_applied({"thawed_cells": [], "bonus_triggered": true})
	t.assert_eq(layer.get_active_label_count(), 1, "Clearing spicy bonus tile spawns 2x SPICY BOOST label")
	main_node.free()
