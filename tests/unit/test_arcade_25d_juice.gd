class_name TestArcade25dJuice
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 8.3 — 2.5D Arcade Juice & Coin-Collection Victory")
	_test_charge_orb_layer(t)
	_test_victory_coin_celebration(t)
	_test_main_and_victory_integration(t)


static func _test_charge_orb_layer(t: RefCounted) -> void:
	var layer: ChargeOrbLayer = ChargeOrbLayer.new()
	var gv: BentoGridView = BentoGridView.new()
	gv.size = Vector2(640.0, 640.0)
	var cells: Array[Vector2i] = []
	var flavors: Dictionary = {}
	for i: int in range(10):
		var c: Vector2i = Vector2i(i % 8, i / 8)
		cells.append(c)
		flavors[c] = PieceCatalog.Flavor.CHILI

	var spawned: int = layer.spawn_tile_to_cannon_orbs(cells, flavors, gv, Vector2(220.0, 180.0))
	t.assert_eq(spawned, ChargeOrbLayer.MAX_ORBS_PER_CLEAR, "Caps orb spawn at MAX_ORBS_PER_CLEAR (8)")
	t.assert_eq(layer.get_active_orb_count(), 8, "8 orbs queued immediately")
	layer.step_orbs(0.15)
	t.assert_true(layer.get_active_orb_count() > 0, "Orbs remain mid-flight at 0.15s")
	layer.step_orbs(0.60)
	t.assert_eq(layer.get_active_orb_count(), 0, "All orbs arrive at cannon muzzle after 0.60s")

	layer.spawn_extruded_ribbon("DOUBLE CLEAR!", Vector2(540.0, 320.0))
	t.assert_eq(layer.get_active_ribbon_count(), 1, "Extruded ribbon queued")
	layer.step_orbs(1.0)
	t.assert_eq(layer.get_active_ribbon_count(), 0, "Extruded ribbon expires cleanly after 1.0s")
	gv.free()
	layer.free()


static func _test_victory_coin_celebration(t: RefCounted) -> void:
	var celeb: VictoryCoinCelebration = VictoryCoinCelebration.new()
	celeb.start_celebration(120, 320)
	t.assert_true(celeb.is_animating(), "Coin celebration starts animating")
	t.assert_eq(celeb.get_displayed_earned(), 0, "Displayed earned starts at 0")
	t.assert_eq(celeb.get_displayed_total(), 200, "Displayed total starts at start_total (200)")

	celeb.step_celebration(0.40)
	t.assert_true(celeb.get_displayed_earned() > 0 and celeb.get_displayed_earned() < 120, "Displayed earned rolls upward mid-animation")
	celeb.step_celebration(1.10)
	t.assert_false(celeb.is_animating(), "Celebration finishes after 1.1s")
	t.assert_eq(celeb.get_displayed_earned(), 120, "Settles at exact earned coins (120)")
	t.assert_eq(celeb.get_displayed_total(), 320, "Settles at exact total coins (320)")
	celeb.free()


static func _test_main_and_victory_integration(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var orbs: ChargeOrbLayer = main_node.get("charge_orbs") as ChargeOrbLayer
	var overlay: GameFlowOverlay = main_node.get("flow_overlay") as GameFlowOverlay
	t.assert_true(orbs != null, "Main mounts ChargeOrbLayer")

	overlay.show_victory(1, {"stars": 3, "coins_earned": 100, "total_coins": 250, "next_stage_id": 2}, false)
	var found_celeb: bool = false
	for child: Node in overlay.find_children("*", "VictoryCoinCelebration", true, false):
		if child is VictoryCoinCelebration:
			found_celeb = true
	t.assert_true(found_celeb, "Victory screen mounts VictoryCoinCelebration")
	main_node.free()
