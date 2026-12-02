extends SceneTree

const TestAssertScript := preload("res://tests/test_assert.gd")
const TestMainShellScript := preload("res://tests/unit/test_main_shell.gd")
const TestCiConfigScript := preload("res://tests/unit/test_ci_config.gd")
const TestBoardAndCatalogScript := preload("res://tests/unit/test_board_and_catalog.gd")
const TestGridRulesScript := preload("res://tests/unit/test_grid_rules.gd")
const TestTrayGeneratorScript := preload("res://tests/unit/test_tray_generator.gd")
const TestStageSimulatorScript := preload("res://tests/unit/test_stage_simulator.gd")
const TestBentoRendererScript := preload("res://tests/unit/test_bento_renderer.gd")
const TestDragAndDropScript := preload("res://tests/unit/test_drag_and_drop.gd")
const TestClearFeedbackScript := preload("res://tests/unit/test_clear_feedback.gd")
const TestHighwayAndTruckScript := preload("res://tests/unit/test_highway_and_truck.gd")
const TestKaijuActorScript := preload("res://tests/unit/test_kaiju_actor.gd")
const TestCombatEventBusScript := preload("res://tests/unit/test_combat_event_bus.gd")
const TestStageFlowScript := preload("res://tests/unit/test_stage_flow.gd")
const TestBossHazardsScript := preload("res://tests/unit/test_boss_hazards.gd")
const TestGarageUpgradesScript := preload("res://tests/unit/test_garage_upgrades.gd")
const TestSaveManagerScript := preload("res://tests/unit/test_save_manager.gd")
const TestSpriteIntegrationScript := preload("res://tests/unit/test_sprite_integration.gd")
const TestJuiceFxScript := preload("res://tests/unit/test_juice_fx.gd")
const TestAudioAndHapticsScript := preload("res://tests/unit/test_audio_and_haptics.gd")
const TestBalanceAndQaScript := preload("res://tests/unit/test_balance_and_qa.gd")
const TestStoreMetadataScript := preload("res://tests/unit/test_store_metadata.gd")
const TestReleasePipelineScript := preload("res://tests/unit/test_release_pipeline.gd")
const TestPlatformBridgeScript := preload("res://tests/unit/test_platform_bridge.gd")
const TestWebUxFramingScript := preload("res://tests/unit/test_web_ux_framing.gd")
const TestMonetizationAndEndlessScript := preload("res://tests/unit/test_monetization_and_endless.gd")
const TestCrazyGamesPortalKitScript := preload("res://tests/unit/test_crazygames_portal_kit.gd")
const TestPcAndQaPolishScript := preload("res://tests/unit/test_pc_and_qa_polish.gd")
const TestStoreAndBoostersScript := preload("res://tests/unit/test_store_and_boosters.gd")
const TestArcade25dJuiceScript := preload("res://tests/unit/test_arcade_25d_juice.gd")
const TestPhase8TitleAndAudioScript := preload("res://tests/unit/test_phase8_title_and_audio.gd")
const TestPhase85PolishScript := preload("res://tests/unit/test_phase85_polish.gd")


func _initialize() -> void:
	var t: RefCounted = TestAssertScript.new()

	print("=== Kaiju Bento Headless Test Suite ===")
	_run_scaffold_smoke_tests(t)
	TestMainShellScript.run(t)
	TestCiConfigScript.run(t)
	TestBoardAndCatalogScript.run(t)
	TestGridRulesScript.run(t)
	TestTrayGeneratorScript.run(t)
	TestStageSimulatorScript.run(t)
	TestBentoRendererScript.run(t)
	TestDragAndDropScript.run(t)
	TestClearFeedbackScript.run(t)
	TestHighwayAndTruckScript.run(t)
	TestKaijuActorScript.run(t)
	TestCombatEventBusScript.run(t)
	TestStageFlowScript.run(t)
	TestBossHazardsScript.run(t)
	TestGarageUpgradesScript.run(t)
	TestSaveManagerScript.run(t)
	TestSpriteIntegrationScript.run(t)
	TestJuiceFxScript.run(t)
	TestAudioAndHapticsScript.run(t)
	TestBalanceAndQaScript.run(t)
	TestStoreMetadataScript.run(t)
	TestReleasePipelineScript.run(t)
	TestPlatformBridgeScript.run(t)
	TestWebUxFramingScript.run(t)
	TestMonetizationAndEndlessScript.run(t)
	TestCrazyGamesPortalKitScript.run(t)
	TestPcAndQaPolishScript.run(t)
	TestStoreAndBoostersScript.run(t)
	TestArcade25dJuiceScript.run(t)
	TestPhase8TitleAndAudioScript.run(t)
	TestPhase85PolishScript.run(t)

	print("---------------------------------------")
	print(t.summary())

	if t.failed > 0:
		for msg: String in t.failures:
			printerr(msg)
		quit(1)
		return

	print("ALL TESTS PASSED")
	quit(0)


func _run_scaffold_smoke_tests(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 0.1 — Project Scaffold & Settings")

	# Project settings verification (D-001, D-006)
	t.assert_eq(
		ProjectSettings.get_setting("application/config/name"),
		"Kaiju Bento: Monster Trucker Express",
		"Project name matches locked title"
	)
	t.assert_eq(
		int(ProjectSettings.get_setting("display/window/size/viewport_width")),
		1080,
		"Viewport width is 1080"
	)
	t.assert_eq(
		int(ProjectSettings.get_setting("display/window/size/viewport_height")),
		1920,
		"Viewport height is 1920"
	)
	t.assert_eq(
		int(ProjectSettings.get_setting("display/window/handheld/orientation")),
		1,
		"Handheld orientation is portrait (1)"
	)
	t.assert_eq(
		str(ProjectSettings.get_setting("display/window/stretch/mode")),
		"canvas_items",
		"Stretch mode is canvas_items"
	)
	t.assert_eq(
		str(ProjectSettings.get_setting("display/window/stretch/aspect")),
		"expand",
		"Stretch aspect is expand"
	)
	t.assert_eq(
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method")),
		"gl_compatibility",
		"Desktop renderer is gl_compatibility"
	)
	t.assert_eq(
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile")),
		"gl_compatibility",
		"Mobile renderer is gl_compatibility"
	)

	# Required directory scaffold verification (D-008)
	var required_dirs: PackedStringArray = PackedStringArray([
		"res://src/core",
		"res://src/scenes",
		"res://src/data",
		"res://assets",
		"res://tests",
		"res://tests/unit",
	])
	for dir_path: String in required_dirs:
		t.assert_true(
			DirAccess.dir_exists_absolute(dir_path),
			"Directory exists: %s" % dir_path
		)
