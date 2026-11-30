class_name TestJuiceFx
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 5.2 — Game Juice Pass (Hit-Stop, Recoil, Particles, Popups & Vignette)")
	_test_comic_callouts(t)
	_test_juice_layer_effects(t)
	_test_main_juice_integration(t)


static func _test_comic_callouts(t: RefCounted) -> void:
	t.assert_eq(JuiceFxLayer.pick_comic_callout({"lines_cleared": 0}), "", "Zero lines yields empty callout")
	t.assert_eq(JuiceFxLayer.pick_comic_callout({"lines_cleared": 1, "new_streak": 1, "same_flavor_lines": 0}), "DELICIOUS!", "1 line yields DELICIOUS!")
	t.assert_eq(JuiceFxLayer.pick_comic_callout({"lines_cleared": 2, "new_streak": 1}), "DOUBLE DELICIOUS!", "2 lines yields DOUBLE DELICIOUS!")
	t.assert_eq(JuiceFxLayer.pick_comic_callout({"lines_cleared": 3, "new_streak": 1}), "SUPREME BENTO!", "3+ lines yields SUPREME BENTO!")
	t.assert_eq(JuiceFxLayer.pick_comic_callout({"lines_cleared": 1, "new_streak": 3}), "COMBO x3!", "Streak 3 yields COMBO x3!")
	t.assert_eq(JuiceFxLayer.pick_comic_callout({"lines_cleared": 1, "new_streak": 1, "same_flavor_lines": 1}), "PURE FLAVOR!", "Same-flavor line yields PURE FLAVOR!")


static func _test_juice_layer_effects(t: RefCounted) -> void:
	var fx: JuiceFxLayer = JuiceFxLayer.new()
	var target: Control = Control.new()
	target.position = Vector2(10.0, 20.0)
	fx.set_recoil_target(target)

	# Hit-stop
	fx.trigger_hit_stop(0.06)
	t.assert_true(fx.is_hit_stop_active(), "trigger_hit_stop activates hit-stop")
	fx.step_juice(0.03)
	t.assert_true(fx.is_hit_stop_active(), "Hit-stop stays active mid-window")
	fx.step_juice(0.05)
	t.assert_false(fx.is_hit_stop_active(), "Hit-stop clears after duration")

	# Camera recoil
	fx.trigger_camera_recoil(12.0, 0.20)
	t.assert_true(fx.is_recoiling(), "trigger_camera_recoil activates recoil")
	t.assert_true(fx.get_recoil_offset().length() > 0.0, "Recoil applies non-zero offset")
	fx.step_juice(0.25)
	t.assert_false(fx.is_recoiling(), "Recoil settles after duration")
	t.assert_eq(target.position, Vector2(10.0, 20.0), "Recoil target restores exact base position")

	# Particles & comic popups
	fx.spawn_steam_broth_burst(Vector2(200.0, 300.0), PieceCatalog.Flavor.CHILI, 12)
	fx.spawn_comic_popup("DELICIOUS!", Vector2(540.0, 400.0))
	t.assert_eq(fx.get_active_particle_count(), 12, "Burst spawns 12 steam/broth particles")
	t.assert_eq(fx.get_active_popup_count(), 1, "spawn_comic_popup spawns 1 comic callout")
	fx.step_juice(1.2)
	t.assert_eq(fx.get_active_particle_count(), 0, "Particles expire cleanly")
	t.assert_eq(fx.get_active_popup_count(), 0, "Comic popups expire cleanly")

	# Danger vignette
	fx.set_danger_intensity(0.60)
	t.assert_false(fx.is_danger_vignette_active(), "Danger vignette inactive at 60% distance")
	fx.set_danger_intensity(0.10)
	t.assert_true(fx.is_danger_vignette_active(), "Danger vignette activates below 25% distance")
	t.assert_true(fx.get_danger_intensity() > 0.5, "10% distance produces strong danger intensity")

	target.free()
	fx.free()


static func _test_main_juice_integration(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var fx: JuiceFxLayer = main_node.get("juice_fx") as JuiceFxLayer
	var sim: StageSimulator = main_node.get("simulator") as StageSimulator
	var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus

	t.assert_true(fx != null, "Main mounts JuiceFxLayer")

	# Simulate 2-line clear event through CombatEventBus
	bus.on_grid_move_applied({
		"placed": true,
		"lines_cleared": 2,
		"total_firepower": 300,
		"new_streak": 1,
		"same_flavor_lines": 0,
		"cleared_cell_flavors": {Vector2i(0, 0): PieceCatalog.Flavor.CHILI},
	})
	t.assert_true(fx.is_hit_stop_active(), "2-line clear triggers micro hit-stop")
	t.assert_true(fx.is_recoiling(), "Cannon fire triggers camera recoil")
	t.assert_true(fx.get_active_particle_count() >= 10, "Cannon fire spawns steam/broth burst")
	t.assert_eq(fx.get_active_popup_count(), 1, "2-line clear spawns comic popup")

	# Danger zone activates vignette on combat tick
	fx.step_juice(0.10)
	sim.distance = 12.0
	bus.step_combat(0.05)
	t.assert_true(fx.is_danger_vignette_active(), "Low Kaiju distance activates screen-edge danger vignette")

	main_node.free()
