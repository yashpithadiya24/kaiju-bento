class_name TestCrazyGamesPortalKit
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 7.4 — CrazyGames 3-Cover Kit & Multi-Portal Web CI")

	var c16: Texture2D = load("res://store/crazygames/cover_16x9_1920x1080.png") as Texture2D
	var c23: Texture2D = load("res://store/crazygames/cover_2x3_800x1200.png") as Texture2D
	var c11: Texture2D = load("res://store/crazygames/cover_1x1_800x800.png") as Texture2D
	t.assert_true(c16 != null and c16.get_size() == Vector2(1920.0, 1080.0), "16:9 CrazyGames cover is 1920x1080")
	t.assert_true(c23 != null and c23.get_size() == Vector2(800.0, 1200.0), "2:3 CrazyGames cover is 800x1200")
	t.assert_true(c11 != null and c11.get_size() == Vector2(800.0, 800.0), "1:1 CrazyGames cover is 800x800")

	var cfg: ConfigFile = ConfigFile.new()
	t.assert_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg loads cleanly")
	t.assert_eq(str(cfg.get_value("preset.4", "name", "")), "Web CrazyGames", "Preset 4 is Web CrazyGames")
	t.assert_false(bool(cfg.get_value("preset.4.options", "variant/thread_support", true)), "Web CrazyGames disables thread_support")

	t.assert_true(FileAccess.file_exists("res://web/poki_head.html"), "web/poki_head.html exists")
	var poki_html: String = FileAccess.get_file_as_string("res://web/poki_head.html")
	t.assert_true(poki_html.contains("poki-sdk.js"), "poki_head.html loads Poki SDK v2")

	t.assert_true(FileAccess.file_exists("res://tools/inject_portal_sdk.py"), "tools/inject_portal_sdk.py exists")
	t.assert_true(FileAccess.file_exists("res://store/CRAZYGAMES_SUBMISSION_CHECKLIST.md"), "CrazyGames submission checklist exists")

	var wf_path: String = "res://.github/workflows/web-portals-build.yml"
	t.assert_true(FileAccess.file_exists(wf_path), "web-portals-build.yml exists")
	var yml: String = FileAccess.get_file_as_string(wf_path)
	t.assert_true(yml.contains("workflow_dispatch:"), "Portal CI supports workflow_dispatch")
	t.assert_false(yml.contains("pull_request:"), "Portal CI does not trigger on pull_request (D-005)")
	t.assert_true(yml.contains("crazygames_head.html") and yml.contains("poki_head.html"), "Portal CI packages both CrazyGames and Poki zips")
