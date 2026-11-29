class_name TestCiConfig
extends RefCounted

const EXPORT_PRESETS_PATH := "res://export_presets.cfg"
const WORKFLOW_PATH := "res://.github/workflows/phase-build.yml"


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 0.3 — Export Presets & On-Demand CI Config")

	t.assert_true(
		bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false)),
		"ETC2/ASTC VRAM compression is enabled for Web mobile & Android exports"
	)
	t.assert_true(FileAccess.file_exists(EXPORT_PRESETS_PATH), "export_presets.cfg exists")

	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(EXPORT_PRESETS_PATH)
	t.assert_eq(err, OK, "export_presets.cfg parses cleanly")

	if err == OK:
		t.assert_eq(str(cfg.get_value("preset.0", "name", "")), "Web", "Preset 0 name is Web")
		t.assert_eq(str(cfg.get_value("preset.0", "platform", "")), "Web", "Preset 0 platform is Web")
		t.assert_eq(
			str(cfg.get_value("preset.0", "export_path", "")),
			"builds/web/index.html",
			"Web export path targets builds/web/index.html"
		)
		t.assert_false(
			bool(cfg.get_value("preset.0.options", "variant/thread_support", true)),
			"Web preset disables thread_support for single-threaded HTML5"
		)

		t.assert_eq(str(cfg.get_value("preset.1", "name", "")), "Android", "Preset 1 name is Android")
		t.assert_eq(str(cfg.get_value("preset.1", "platform", "")), "Android", "Preset 1 platform is Android")
		t.assert_eq(
			str(cfg.get_value("preset.1", "export_path", "")),
			"builds/android/kaiju-bento-debug.apk",
			"Android export path targets builds/android/kaiju-bento-debug.apk"
		)
		t.assert_eq(
			str(cfg.get_value("preset.1.options", "package/unique_name", "")),
			"com.yash.kaijubento",
			"Android package ID matches D-007 (com.yash.kaijubento)"
		)
		t.assert_eq(
			int(cfg.get_value("preset.1.options", "gradle_build/export_format", -1)),
			0,
			"Android export format is APK (0)"
		)

	t.assert_true(FileAccess.file_exists(WORKFLOW_PATH), "phase-build.yml exists")
	if FileAccess.file_exists(WORKFLOW_PATH):
		var yml: String = FileAccess.get_file_as_string(WORKFLOW_PATH)
		t.assert_true(yml.contains("workflow_dispatch:"), "CI supports manual workflow_dispatch")
		t.assert_true(yml.contains("phase-*"), "CI triggers on phase-* tags")
		t.assert_false(yml.contains("pull_request:"), "CI does NOT trigger on pull_request (D-005)")
		t.assert_true(yml.contains("GODOT_VERSION: \"4.7.1\""), "CI pins Godot 4.7.1 (D-001)")
		t.assert_true(yml.contains("res://tests/run_tests.gd"), "CI runs headless test suite before export")
		t.assert_true(yml.contains("deploy-pages@v4"), "CI deploys Web build to GitHub Pages")
