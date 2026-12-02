extends Control

@onready var safe_area_margin: MarginContainer = $SafeAreaMargin
@onready var top_highway_panel: ColorRect = %TopHighwayPanel
@onready var bottom_bento_panel: ColorRect = %BottomBentoPanel
@onready var bento_grid_placeholder: ColorRect = %BentoGridPlaceholder
@onready var tray_bar: HBoxContainer = %TrayBar

var simulator: StageSimulator = null
var grid_view: BentoGridView = null
var tray_views: Array[TraySlotView] = []
var booster_hud: BoosterHudBar = null
var feedback_layer: BentoFeedbackLayer = null
var drag_preview: DragPreview = null
var drag_controller: BentoDragController = null
var keyboard_controller: KeyboardBentoController = null
var highway_viewport: HighwayViewport = null
var combat_bus: CombatEventBus = null
var hazard_controller: BossHazardController = null
var juice_fx: JuiceFxLayer = null
var charge_orbs: ChargeOrbLayer = null
var audio_manager: AudioHapticsManager = null
var platform_bridge: PlatformBridge = null
var monetization: MonetizationController = null
var frame_controller: ViewportFrameController = null
var onboarding_hint: OnboardingHintLayer = null
var session: CampaignSession = CampaignSession.new()
var flow_overlay: GameFlowOverlay = null
var current_stage_id: int = 1
var endless_wave: int = 0
var _store_tab: String = "upgrades"
var _menu_audio_unlocked: bool = false
var _last_summary: Dictionary = {}
var save_path: String = SaveManager.DEFAULT_SAVE_PATH

func _ready() -> void:
	_apply_safe_area_margins()
	if get_viewport() != null: MainViewBuilder.connect_once(get_viewport().size_changed, _apply_safe_area_margins)
	SaveManager.load_session(session, save_path)
	setup_bento_views(1)
	if OS.has_feature("web") and platform_bridge != null and platform_bridge.load_session_from_cloud(session):
		if audio_manager != null: audio_manager.apply_settings(session.settings)
	open_title_screen()
	platform_bridge.notify_loading_finished()

func _input(event: InputEvent) -> void:
	if _menu_audio_unlocked: return
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and event.is_pressed():
		_menu_audio_unlocked = true
		if audio_manager != null and not audio_manager.is_muted(): audio_manager.start_bgm()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_persist_session()
		if audio_manager != null: audio_manager.stop_bgm()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if flow_overlay != null and flow_overlay.get_screen_state() == GameFlowOverlay.ScreenState.GAMEPLAY and audio_manager != null:
			audio_manager.start_bgm()

func setup_bento_views(stage_id: int = 1, custom_cfg: Dictionary = {}) -> void:
	current_stage_id = stage_id
	endless_wave = int(custom_cfg.get("wave", 0)) if bool(custom_cfg.get("is_endless", false)) else 0
	simulator = StageSimulator.new(stage_id, -1, session.get_upgrade_modifiers())
	if not custom_cfg.is_empty(): simulator.apply_custom_config(custom_cfg)
	var grid_host: ColorRect = bento_grid_placeholder if bento_grid_placeholder != null else get_node_or_null("%BentoGridPlaceholder") as ColorRect
	grid_view = MainViewBuilder.ensure_grid(grid_host, grid_view)
	tray_bar = tray_bar if tray_bar != null else get_node_or_null("%TrayBar") as HBoxContainer
	MainViewBuilder.ensure_tray(tray_bar, tray_views)
	booster_hud = MainViewBuilder.ensure_booster_bar(tray_bar, booster_hud)
	if booster_hud != null:
		MainViewBuilder.connect_once(booster_hud.booster_clicked, _on_booster_clicked)
		MainViewBuilder.connect_once(booster_hud.booster_ad_clicked, _on_midgame_booster_ad)
		booster_hud.refresh_counts(session)
	if feedback_layer == null: feedback_layer = _mount_child(BentoFeedbackLayer.new(), "", true) as BentoFeedbackLayer
	if drag_preview == null: drag_preview = _mount_child(DragPreview.new(), "", true) as DragPreview
	if drag_controller == null: drag_controller = _mount_child(BentoDragController.new()) as BentoDragController
	drag_controller.bind(simulator, grid_view, tray_views, drag_preview)
	MainViewBuilder.connect_once(drag_controller.move_applied, _on_move_applied)
	if keyboard_controller == null: keyboard_controller = _mount_child(KeyboardBentoController.new(), "KeyboardBentoController") as KeyboardBentoController
	keyboard_controller.bind(simulator, grid_view)
	MainViewBuilder.connect_once(keyboard_controller.move_applied, _on_move_applied)
	MainViewBuilder.connect_once(keyboard_controller.pause_requested, toggle_pause)
	MainViewBuilder.connect_once(keyboard_controller.mute_requested, toggle_mute)
	_set_controls_active(true)
	top_highway_panel = top_highway_panel if top_highway_panel != null else get_node_or_null("%TopHighwayPanel") as ColorRect
	highway_viewport = MainViewBuilder.ensure_highway(top_highway_panel, highway_viewport)
	if highway_viewport != null:
		highway_viewport.sync_from_simulator(simulator); MainViewBuilder.apply_equipped_skin(highway_viewport, session)
		MainViewBuilder.connect_once(highway_viewport.mute_button_pressed, toggle_mute)
		MainViewBuilder.connect_once(highway_viewport.pause_button_pressed, pause_game)
	if combat_bus == null: combat_bus = _mount_child(CombatEventBus.new(), "CombatEventBus") as CombatEventBus
	combat_bus.bind(simulator, highway_viewport); combat_bus.set_chase_active(true)
	MainViewBuilder.connect_once(combat_bus.stage_state_changed, _on_stage_state_changed)
	if hazard_controller == null: hazard_controller = _mount_child(BossHazardController.new(), "BossHazardController") as BossHazardController
	hazard_controller.bind(simulator, combat_bus, highway_viewport, grid_view, tray_bar, feedback_layer)
	if juice_fx == null: juice_fx = _mount_child(JuiceFxLayer.new(), "JuiceFxLayer", true) as JuiceFxLayer
	juice_fx.set_recoil_target(highway_viewport); juice_fx.clear_all(); combat_bus.bind_juice(juice_fx)
	if charge_orbs == null: charge_orbs = _mount_child(ChargeOrbLayer.new(), "ChargeOrbLayer", true) as ChargeOrbLayer
	charge_orbs.clear_all(); combat_bus.bind_charge_orbs(charge_orbs, grid_view); hazard_controller.bind_charge_orbs(charge_orbs)
	if audio_manager == null: audio_manager = _mount_child(AudioHapticsManager.new(), "AudioHapticsManager") as AudioHapticsManager
	audio_manager.apply_settings(session.settings); combat_bus.bind_audio(audio_manager)
	if onboarding_hint == null: onboarding_hint = _mount_child(OnboardingHintLayer.new(), "OnboardingHintLayer", true) as OnboardingHintLayer
	if not session.tutorial_seen and not tray_views.is_empty(): onboarding_hint.start_for_stage(stage_id, tray_views[0], grid_view)
	if platform_bridge == null: platform_bridge = _mount_child(PlatformBridge.new(), "PlatformBridge") as PlatformBridge
	MainViewBuilder.connect_once(platform_bridge.sdk_mute_changed, _on_sdk_mute_changed)
	MainViewBuilder.connect_once(platform_bridge.tab_visibility_changed, _on_tab_visibility_changed)
	audio_manager.set_sdk_muted(platform_bridge.is_sdk_muted())
	if highway_viewport != null: highway_viewport.set_muted_display(audio_manager.is_muted())
	combat_bus.bind_platform(platform_bridge)
	if monetization == null: monetization = _mount_child(MonetizationController.new(), "MonetizationController") as MonetizationController
	monetization.bind(platform_bridge, session, save_path); monetization.reset_run_flags()
	if flow_overlay == null: flow_overlay = _mount_child(GameFlowOverlay.new(), "GameFlowOverlay", true) as GameFlowOverlay; MainViewBuilder.connect_flow_overlay(flow_overlay, self)
	flow_overlay.audio_manager = audio_manager; flow_overlay.set_muted_state(audio_manager.is_muted()); flow_overlay.show_gameplay()
	refresh_bento_views()
func _set_controls_active(active: bool) -> void:
	if drag_controller != null: drag_controller.enabled = active
	if keyboard_controller != null: keyboard_controller.gameplay_active = active
func _persist_session() -> void: SaveManager.save_session(session, save_path); if platform_bridge != null: platform_bridge.save_session_to_cloud(session)
func _on_sdk_mute_changed(muted: bool) -> void:
	if audio_manager == null: return
	audio_manager.set_sdk_muted(muted)
	if highway_viewport != null: highway_viewport.set_muted_display(audio_manager.is_muted())
	if flow_overlay != null: flow_overlay.set_muted_state(audio_manager.is_muted())
func _on_tab_visibility_changed(hidden: bool) -> void:
	if hidden: _persist_session(); if audio_manager != null: audio_manager.stop_bgm(); pause_game()
func _mount_child(node: Node, node_name: String = "", full_rect: bool = false) -> Node:
	if not node_name.is_empty(): node.name = node_name
	if full_rect and node is Control: (node as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(node); return node
func _pause_for_menu() -> void:
	_set_controls_active(false)
	if combat_bus != null: combat_bus.set_chase_active(false)
	if platform_bridge != null: platform_bridge.notify_gameplay_stop()
func pause_game() -> void:
	if flow_overlay == null or flow_overlay.get_screen_state() != GameFlowOverlay.ScreenState.GAMEPLAY: return
	_pause_for_menu(); flow_overlay.show_pause(endless_wave if endless_wave > 0 else current_stage_id)
func resume_game() -> void:
	if flow_overlay == null or flow_overlay.get_screen_state() != GameFlowOverlay.ScreenState.PAUSED: return
	flow_overlay.show_gameplay(); _begin_active_run(); if combat_bus != null: combat_bus.set_chase_active(true)
func toggle_pause() -> void:
	if flow_overlay == null: return
	if flow_overlay.get_screen_state() == GameFlowOverlay.ScreenState.PAUSED: resume_game()
	elif flow_overlay.get_screen_state() == GameFlowOverlay.ScreenState.GAMEPLAY: pause_game()
func _unlock_menu_bgm() -> void:
	if audio_manager != null and not audio_manager.is_muted(): audio_manager.start_bgm()
func open_title_screen() -> void: _pause_for_menu(); if flow_overlay != null: flow_overlay.show_title()
func open_stage_map() -> void: _pause_for_menu(); _unlock_menu_bgm(); if flow_overlay != null: flow_overlay.show_stage_map(session)
func open_garage() -> void: _pause_for_menu(); _unlock_menu_bgm(); _store_tab = "upgrades"; if flow_overlay != null: flow_overlay.show_garage(session, _store_tab)
func _refresh_store() -> void:
	if audio_manager != null: audio_manager.play_sfx("snap")
	if flow_overlay != null: flow_overlay.show_garage(session, _store_tab)
func _on_store_tab_changed(tab: String) -> void: _store_tab = tab; _refresh_store()
func _on_upgrade_purchased(upgrade_id: String) -> void:
	if bool(session.purchase_upgrade(upgrade_id).get("purchased", false)): _persist_session()
	_refresh_store()
func _on_upgrade_ad_requested(upgrade_id: String) -> void:
	if monetization != null: monetization.request_store_reward("upgrade", upgrade_id, func(_ok: bool) -> void: _refresh_store())
func _on_booster_purchased(booster_id: String) -> void:
	if session.purchase_booster(booster_id): _persist_session()
	_refresh_store()
func _on_booster_ad_requested(booster_id: String) -> void:
	if monetization != null: monetization.request_store_reward("booster", booster_id, func(_ok: bool) -> void: _refresh_store())
func _on_skin_selected(skin_id: String) -> void:
	if bool(session.purchase_or_equip_skin(skin_id).get("ok", false)): _persist_session(); MainViewBuilder.apply_equipped_skin(highway_viewport, session)
	_refresh_store()
func _on_booster_clicked(booster_id: String) -> void:
	if simulator == null or simulator.is_finished() or not session.consume_booster(booster_id): return
	if not _trigger_booster_effect(booster_id): session.add_booster(booster_id, 1); return
	_persist_session()
	if booster_hud != null: booster_hud.refresh_counts(session)
func _on_midgame_booster_ad(booster_id: String) -> void:
	if simulator != null and not simulator.is_finished() and monetization != null:
		monetization.request_midgame_booster_ad(booster_id, func(ok: bool) -> void: if ok: _trigger_booster_effect(booster_id))
func _trigger_booster_effect(booster_id: String) -> bool:
	if simulator == null or simulator.is_finished(): return false
	var res: Dictionary = simulator.apply_booster(booster_id)
	if not bool(res.get("applied", false)): return false
	MainViewBuilder.apply_booster_fx(booster_id, res, self); return true
func start_stage(stage_id: int) -> void: setup_bento_views(stage_id); _begin_active_run()
func start_endless_wave(wave: int) -> void: setup_bento_views(1, EndlessModeRules.build_wave_config(wave)); _begin_active_run()
func _begin_active_run() -> void:
	_set_controls_active(true); if booster_hud != null: booster_hud.refresh_counts(session)
	if feedback_layer != null: feedback_layer.clear_all()
	if audio_manager != null: audio_manager.start_bgm()
	if platform_bridge != null: platform_bridge.notify_gameplay_start()
func _run_midgame_restart(sid: int) -> void: monetization.run_midgame_then(func() -> void: if endless_wave > 0: start_endless_wave(endless_wave) else: start_stage(sid))
func _run_midgame_advance(sid: int) -> void: monetization.run_midgame_then(func() -> void: if endless_wave > 0: start_endless_wave(endless_wave + 1) else: start_stage(sid))
func _on_double_coins_requested() -> void:
	if monetization == null: return
	monetization.request_double_coins(int(_last_summary.get("coins_earned", 0)), func(ok: bool) -> void:
		if ok and flow_overlay != null: _last_summary["total_coins"] = session.coins; flow_overlay.show_victory(endless_wave if endless_wave > 0 else current_stage_id, _last_summary, false))
func _on_revive_ad_requested() -> void:
	if monetization != null: monetization.request_revive_via_ad(func(ok: bool) -> void: if ok: _apply_revive())
func _on_revive_coins_requested() -> void:
	if monetization != null and monetization.purchase_revive_with_coins(): _apply_revive()
func _apply_revive() -> void:
	MonetizationController.apply_revive_to_simulator(simulator); refresh_bento_views()
	if highway_viewport != null: highway_viewport.sync_from_simulator(simulator)
	if flow_overlay != null: flow_overlay.show_gameplay()
	_set_controls_active(true); if combat_bus != null: combat_bus.bind(simulator, highway_viewport); combat_bus.set_chase_active(true)
	if platform_bridge != null: platform_bridge.notify_gameplay_start()
func toggle_mute() -> bool:
	if audio_manager == null or audio_manager.is_sdk_muted(): return audio_manager != null and audio_manager.is_sdk_muted()
	var muted: bool = audio_manager.toggle_mute(); session.settings["muted"] = audio_manager.is_muted(); _persist_session()
	if highway_viewport != null: highway_viewport.set_muted_display(muted)
	if flow_overlay != null:
		flow_overlay.set_muted_state(muted)
		var st: int = flow_overlay.get_screen_state()
		if st == GameFlowOverlay.ScreenState.TITLE: flow_overlay.show_title()
		elif st == GameFlowOverlay.ScreenState.STAGE_MAP: flow_overlay.show_stage_map(session)
		elif st == GameFlowOverlay.ScreenState.PAUSED: flow_overlay.show_pause(endless_wave if endless_wave > 0 else current_stage_id)
	return muted
func _on_stage_state_changed(new_state: int) -> void:
	_set_controls_active(false); if combat_bus != null: combat_bus.set_chase_active(false)
	if flow_overlay == null or simulator == null: return
	var disp_id: int = endless_wave if endless_wave > 0 else current_stage_id
	if new_state == StageSimulator.RunState.VICTORY:
		_last_summary = session.record_endless_wave(endless_wave, int(simulator.stage_config.get("coin_reward", 120))) if endless_wave > 0 else session.record_victory(current_stage_id, simulator.get_distance_ratio())
		if endless_wave > 0: _last_summary["next_stage_id"] = endless_wave + 1
		_persist_session(); flow_overlay.show_victory(disp_id, _last_summary, monetization.can_double_coins() if monetization != null else false)
	elif new_state == StageSimulator.RunState.DEFEAT_CAUGHT or new_state == StageSimulator.RunState.DEFEAT_DEAD_BOARD:
		flow_overlay.show_defeat(disp_id, new_state, monetization.can_revive() if monetization != null else false, session, simulator.get_fullness_ratio())
func _on_move_applied(result: Dictionary) -> void:
	if onboarding_hint != null: onboarding_hint.dismiss()
	if bool(result.get("placed", false)) and not session.tutorial_seen: session.tutorial_seen = true; _persist_session()
	if combat_bus != null: combat_bus.on_grid_move_applied(result)
	elif highway_viewport != null: highway_viewport.sync_from_simulator(simulator)
	if hazard_controller != null: hazard_controller.on_move_applied(result)
	refresh_bento_views(); MainViewBuilder.show_clear_feedback(feedback_layer, grid_view, result)
	if bool(result.get("tray_refilled", false)):
		for i: int in range(tray_views.size()): tray_views[i].play_slide_in(float(i) * 0.05)
func refresh_bento_views() -> void: MainViewBuilder.refresh_bento_views(simulator, grid_view, tray_views)
func _apply_safe_area_margins() -> void:
	if safe_area_margin == null: return
	var vp_size: Vector2 = get_viewport_rect().size
	var margins: Dictionary = compute_safe_margins(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_size(), vp_size)
	if frame_controller == null: frame_controller = _mount_child(ViewportFrameController.new(), "ViewportFrameController") as ViewportFrameController
	frame_controller.mount_on(self); frame_controller.apply_responsive_layout(get_node_or_null("SafeAreaMargin/RootSplit") as BoxContainer, safe_area_margin, margins, vp_size)
static func compute_safe_margins(safe_area: Rect2i, screen_size: Vector2i, viewport_size: Vector2) -> Dictionary:
	if screen_size.x <= 0 or screen_size.y <= 0 or safe_area.size.x <= 0 or safe_area.size.y <= 0 or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}
	var sx: float = viewport_size.x / float(screen_size.x); var sy: float = viewport_size.y / float(screen_size.y)
	var max_h: int = int(round(viewport_size.x * 0.20)); var max_v: int = int(round(viewport_size.y * 0.20))
	return {"left": clampi(int(round(float(maxi(0, safe_area.position.x)) * sx)), 0, max_h), "top": clampi(int(round(float(maxi(0, safe_area.position.y)) * sy)), 0, max_v), "right": clampi(int(round(float(maxi(0, screen_size.x - (safe_area.position.x + safe_area.size.x))) * sx)), 0, max_h), "bottom": clampi(int(round(float(maxi(0, screen_size.y - (safe_area.position.y + safe_area.size.y))) * sy)), 0, max_v)}
