class_name TestSpriteIntegration
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 5.1 — AI 2D Sprite Registry & Integration")
	SpriteRegistry.clear_cache()

	var all_paths: Array[String] = SpriteRegistry.get_all_expected_paths()
	t.assert_eq(all_paths.size(), 21, "SpriteRegistry tracks all 21 Phase 5 sprites")

	var all_loaded: bool = true
	for path: String in all_paths:
		var tex: Texture2D = SpriteRegistry.load_texture(path)
		if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
			all_loaded = false
			break
	t.assert_true(all_loaded, "All 21 Phase 5 PNG sprites load cleanly as valid Texture2D")

	var truck_a: Texture2D = SpriteRegistry.get_mech_truck_texture()
	var truck_b: Texture2D = SpriteRegistry.get_mech_truck_texture()
	t.assert_eq(truck_a, truck_b, "SpriteRegistry caches loaded Texture2D instances")
	t.assert_eq(truck_a.get_size(), Vector2(512.0, 340.0), "mech_truck.png is 512x340")
	t.assert_eq(SpriteRegistry.get_ramen_bowl_texture().get_size(), Vector2(256.0, 256.0), "ramen_bowl.png is 256x256")
	t.assert_eq(SpriteRegistry.get_sky_texture().get_size(), Vector2(1080.0, 500.0), "tokyo_sunset_sky.png is 1080x500")
	t.assert_eq(SpriteRegistry.get_skyline_texture().get_size(), Vector2(1080.0, 320.0), "tokyo_skyline_far.png is 1080x320")

	# Verify all 6 flavor tiles resolve
	var all_tiles_ok: bool = true
	for flv: int in PieceCatalog.FLAVOR_IDS:
		var t_tex: Texture2D = SpriteRegistry.get_tile_texture(flv)
		if t_tex == null or t_tex.get_size() != Vector2(256.0, 256.0):
			all_tiles_ok = false
	t.assert_true(all_tiles_ok, "All 6 flavor tile sprites load at 256x256")

	# Verify all 3 bosses x 3 expressions resolve to distinct 512x512 sprites
	var kaiju_seen: Dictionary = {}
	for b: String in SpriteRegistry.BOSS_IDS:
		for expr: int in [
			KaijuActor.KaijuExpression.HANGRY,
			KaijuActor.KaijuExpression.CHEWING,
			KaijuActor.KaijuExpression.STARRY_EYED,
		]:
			var k_tex: Texture2D = SpriteRegistry.get_kaiju_texture(b, expr)
			if k_tex != null and k_tex.get_size() == Vector2(512.0, 512.0):
				kaiju_seen[k_tex] = true
	t.assert_eq(kaiju_seen.size(), 9, "All 9 boss expression sprites (3x3) load as distinct 512x512 textures")

	t.assert_eq(SpriteRegistry.get_chef_portrait_texture().get_size(), Vector2(256.0, 256.0), "chef_portrait.png loads at 256x256")
	t.assert_eq(SpriteRegistry.get_app_icon_texture().get_size(), Vector2(512.0, 512.0), "app_icon.png loads at 512x512")

	# Verify Title Screen mounts chef portrait TextureRect cleanly
	var overlay: GameFlowOverlay = GameFlowOverlay.new()
	overlay.show_title()
	var found_portrait: bool = false
	for child: Node in overlay.find_children("*", "TextureRect", true, false):
		var tr: TextureRect = child as TextureRect
		if tr.texture == SpriteRegistry.get_chef_portrait_texture():
			found_portrait = true
	t.assert_true(found_portrait, "Title Screen mounts chef_portrait TextureRect")
	overlay.free()
