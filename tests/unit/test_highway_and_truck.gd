class_name TestHighwayAndTruck
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 3.1 — Procedural Highway Backdrop & Mech-Truck")
	_test_highway_backdrop_parallax(t)
	_test_mech_truck_animation(t)
	_test_main_highway_mounting(t)


static func _test_highway_backdrop_parallax(t: RefCounted) -> void:
	var bg: HighwayBackdrop = HighwayBackdrop.new()
	bg.size = Vector2(1080.0, 768.0)

	t.assert_eq(bg.get_road_offset(), 0.0, "Road offset starts at 0")
	t.assert_eq(bg.get_skyline_offset(), 0.0, "Skyline offset starts at 0")
	t.assert_true(bg.get_road_y() > 400.0 and bg.get_road_y() < 600.0, "Road Y aligns inside lower half of top viewport")

	bg.step_scroll(0.2)
	var road_d: float = bg.get_road_offset()
	var sky_d: float = bg.get_skyline_offset()
	t.assert_true(road_d > 0.0, "Road scrolls forward on step_scroll")
	t.assert_true(sky_d > 0.0, "Skyline scrolls forward on step_scroll")
	t.assert_true(road_d > sky_d, "Road scrolls faster than distant skyline (true parallax)")

	bg.speed_multiplier = 2.0
	bg.step_scroll(0.1)
	t.assert_true(bg.get_road_offset() != road_d, "Speed multiplier advances scroll offset")
	bg.free()


static func _test_mech_truck_animation(t: RefCounted) -> void:
	var truck: MechTruckActor = MechTruckActor.new()
	truck.size = Vector2(220.0, 150.0)

	t.assert_eq(truck.get_wheel_angle(), 0.0, "Wheel angle starts at 0")
	t.assert_eq(truck.get_recoil_offset(), 0.0, "Cannon recoil starts at 0")

	truck.step_animation(0.15)
	t.assert_true(truck.get_wheel_angle() > 0.0, "Wheels rotate on step_animation")
	t.assert_true(absf(truck.get_bob_offset()) > 0.0, "Truck suspension bobs during drive")

	truck.trigger_cannon_recoil()
	t.assert_eq(truck.get_recoil_offset(), MechTruckActor.RECOIL_KICK_PX, "trigger_cannon_recoil applies recoil kick")
	truck.step_animation(0.5)
	t.assert_eq(truck.get_recoil_offset(), 0.0, "Cannon recoil decays smoothly back to 0")

	var muzzle: Vector2 = truck.get_cannon_muzzle_global()
	t.assert_true(muzzle.x > 0.0 and muzzle.y >= 0.0, "Cannon muzzle returns valid launch coordinate")
	truck.free()


static func _test_main_highway_mounting(t: RefCounted) -> void:
	var packed: PackedScene = load("res://src/scenes/Main.tscn") as PackedScene
	var main_node: Control = packed.instantiate() as Control
	main_node.call("setup_bento_views", 1)

	var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
	t.assert_true(hv != null, "Main mounts HighwayViewport inside TopHighwayPanel")
	if hv != null:
		t.assert_true(hv.backdrop != null, "HighwayViewport mounts HighwayBackdrop")
		t.assert_true(hv.truck != null, "HighwayViewport mounts MechTruckActor")
		hv.step_scene(0.1)
		t.assert_true(hv.backdrop.get_road_offset() > 0.0, "HighwayViewport.step_scene advances backdrop")
		t.assert_true(hv.truck.get_wheel_angle() > 0.0, "HighwayViewport.step_scene spins truck wheels")

	main_node.free()
