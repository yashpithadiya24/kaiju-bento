class_name TestReleasePipeline
extends RefCounted

const RELEASE_WORKFLOW_PATH: String = "res://.github/workflows/release-build.yml"


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 6.3 — Publishable Release Presets & Signing CI")

	var cfg: ConfigFile = ConfigFile.new()
	t.assert_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg loads cleanly")

	# Preset 2: Android Release AAB
	t.assert_eq(str(cfg.get_value("preset.2", "name", "")), "Android Release AAB", "Preset 2 is Android Release AAB")
	t.assert_true(bool(cfg.get_value("preset.2.options", "gradle_build/use_gradle_build", false)), "AAB preset enables Gradle build")
	t.assert_eq(int(cfg.get_value("preset.2.options", "gradle_build/export_format", -1)), 1, "AAB preset format is 1 (AAB)")
	t.assert_eq(str(cfg.get_value("preset.2.options", "package/unique_name", "")), "com.yash.kaijubento", "AAB package ID matches D-007")
	t.assert_eq(str(cfg.get_value("preset.2.options", "version/name", "")), "1.0.0", "AAB version is 1.0.0")

	# Preset 3: Android Release APK
	t.assert_eq(str(cfg.get_value("preset.3", "name", "")), "Android Release APK", "Preset 3 is Android Release APK")
	t.assert_false(bool(cfg.get_value("preset.3.options", "gradle_build/use_gradle_build", true)), "Release APK uses fast template build")
	t.assert_eq(int(cfg.get_value("preset.3.options", "gradle_build/export_format", -1)), 0, "Release APK format is 0 (APK)")
	t.assert_eq(str(cfg.get_value("preset.3.options", "package/unique_name", "")), "com.yash.kaijubento", "Release APK package ID matches D-007")

	# Release workflow & security checks
	t.assert_true(FileAccess.file_exists(RELEASE_WORKFLOW_PATH), "release-build.yml exists")
	var yml: String = FileAccess.get_file_as_string(RELEASE_WORKFLOW_PATH)
	t.assert_true(yml.contains("workflow_dispatch:"), "Release CI supports workflow_dispatch")
	t.assert_true(yml.contains("\"v*\""), "Release CI triggers on v* release tags")
	t.assert_false(yml.contains("pull_request:"), "Release CI does not trigger on pull_request (D-005)")
	t.assert_true(yml.contains("GODOT_ANDROID_KEYSTORE_RELEASE_PATH"), "Release CI injects Godot Android release keystore env var")
	t.assert_true(yml.contains("Android Release APK") and yml.contains("Android Release AAB"), "Release CI exports both APK and AAB")
	t.assert_true(yml.contains("android/.build_version"), "Release CI writes android/.build_version for Gradle AAB")

	var gi: String = FileAccess.get_file_as_string("res://.gitignore")
	t.assert_true(gi.contains("*.keystore") and gi.contains("*.jks"), ".gitignore blocks accidental keystore commits")
	t.assert_true(FileAccess.file_exists("res://store/RELEASE_SIGNING_GUIDE.md"), "store/RELEASE_SIGNING_GUIDE.md exists")
