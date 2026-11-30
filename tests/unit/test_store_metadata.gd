class_name TestStoreMetadata
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 6.2 — Store Icons, Splash Screen & Web Metadata")

	t.assert_eq(str(ProjectSettings.get_setting("application/config/version", "")), "1.0.0", "Project version is 1.0.0")
	t.assert_eq(
		str(ProjectSettings.get_setting("application/config/icon", "")),
		"res://assets/sprites/ui/app_icon.png",
		"App icon points to app_icon.png"
	)
	t.assert_eq(
		str(ProjectSettings.get_setting("application/boot_splash/image", "")),
		"res://assets/store/splash_portrait.png",
		"Boot splash points to splash_portrait.png"
	)

	var fg: Texture2D = load("res://assets/store/android_adaptive_fg.png") as Texture2D
	var bg: Texture2D = load("res://assets/store/android_adaptive_bg.png") as Texture2D
	var splash: Texture2D = load("res://assets/store/splash_portrait.png") as Texture2D
	var cover: Texture2D = load("res://assets/store/itch_cover_630x500.png") as Texture2D

	t.assert_true(fg != null and fg.get_size() == Vector2(432.0, 432.0), "Adaptive foreground icon loads at 432x432")
	t.assert_true(bg != null and bg.get_size() == Vector2(432.0, 432.0), "Adaptive background icon loads at 432x432")
	t.assert_true(splash != null and splash.get_size() == Vector2(1080.0, 1920.0), "Portrait splash loads at 1080x1920")
	t.assert_true(cover != null and cover.get_size() == Vector2(630.0, 500.0), "itch.io cover loads at 630x500")

	var cfg: ConfigFile = ConfigFile.new()
	t.assert_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg parses cleanly")
	t.assert_true(bool(cfg.get_value("preset.0.options", "html/export_icon", false)), "Web preset enables html/export_icon")
	t.assert_eq(int(cfg.get_value("preset.1.options", "version/code", 0)), 100, "Android version/code is 100")
	t.assert_eq(str(cfg.get_value("preset.1.options", "version/name", "")), "1.0.0", "Android version/name is 1.0.0")
	t.assert_true(bool(cfg.get_value("preset.1.options", "permissions/vibrate", false)), "Android preset enables VIBRATE permission")
	t.assert_eq(
		str(cfg.get_value("preset.1.options", "launcher_icons/adaptive_foreground_432x432", "")),
		"res://assets/store/android_adaptive_fg.png",
		"Android adaptive foreground icon wired"
	)
	t.assert_eq(
		str(cfg.get_value("preset.1.options", "launcher_icons/adaptive_background_432x432", "")),
		"res://assets/store/android_adaptive_bg.png",
		"Android adaptive background icon wired"
	)

	t.assert_true(FileAccess.file_exists("res://store/ITCH_DESCRIPTION.md"), "store/ITCH_DESCRIPTION.md exists")
	var desc: String = FileAccess.get_file_as_string("res://store/ITCH_DESCRIPTION.md")
	t.assert_true(desc.length() > 200, "store/ITCH_DESCRIPTION.md has substantive store copy")
