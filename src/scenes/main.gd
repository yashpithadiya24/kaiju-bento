extends Control

@onready var safe_area_margin: MarginContainer = $SafeAreaMargin
@onready var top_highway_panel: ColorRect = %TopHighwayPanel
@onready var bottom_bento_panel: ColorRect = %BottomBentoPanel
@onready var bento_grid_placeholder: ColorRect = %BentoGridPlaceholder
@onready var tray_bar: HBoxContainer = %TrayBar

var simulator: StageSimulator = null
var grid_view: BentoGridView = null
var tray_views: Array[TraySlotView] = []
var feedback_layer: BentoFeedbackLayer = null
var drag_preview: DragPreview = null
var drag_controller: BentoDragController = null
var highway_viewport: HighwayViewport = null
var combat_bus: CombatEventBus = null
var hazard_controller: BossHazardController = null
var juice_fx: JuiceFxLayer = null
var audio_manager: AudioHapticsManager = null
var session: CampaignSession = CampaignSession.new()
var flow_overlay: GameFlowOverlay = null
var current_stage_id: int = 1
var save_path: String = SaveManager.DEFAULT_SAVE_PATH

func _ready() -> void:
	_apply_safe_area_margins()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_apply_safe_area_margins):
		get_viewport().size_changed.connect(_apply_safe_area_margins)
	SaveManager.load_session(session, save_path)
	setup_bento_views(1)
	open_title_screen()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		SaveManager.save_session(session, save_path)
		if audio_manager != null:
			audio_manager.stop_bgm()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if flow_overlay != null and flow_overlay.get_screen_state() == GameFlowOverlay.ScreenState.GAMEPLAY and audio_manager != null:
			audio_manager.start_bgm()

func setup_bento_views(stage_id: int = 1) -> void:
	current_stage_id = stage_id
	simulator = StageSimulator.new(stage_id, -1, session.get_upgrade_modifiers())
	var grid_host: ColorRect = bento_grid_placeholder if bento_grid_placeholder != null else get_node_or_null("%BentoGridPlaceholder") as ColorRect
	if grid_host != null:
		var grid_label: Label = grid_host.get_node_or_null("GridLabel") as Label
		if grid_label != null:
			grid_label.visible = false
		if grid_view == null:
			grid_view = BentoGridView.new()
			grid_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			grid_host.add_child(grid_view)
	tray_bar = tray_bar if tray_bar != null else get_node_or_null("%TrayBar") as HBoxContainer
	if tray_bar != null and tray_views.is_empty():
		for i: int in range(tray_bar.get_child_count()):
			var slot_container: Control = tray_bar.get_child(i) as Control
			if slot_container == null:
				continue
			var slot_label: Label = slot_container.get_node_or_null("SlotLabel") as Label
			if slot_label != null:
				slot_label.visible = false
			var slot_view: TraySlotView = TraySlotView.new()
			slot_view.slot_index = i
			slot_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			slot_container.add_child(slot_view)
			tray_views.append(slot_view)
	if feedback_layer == null:
		feedback_layer = _mount_child(BentoFeedbackLayer.new(), "", true) as BentoFeedbackLayer
	if drag_preview == null:
		drag_preview = _mount_child(DragPreview.new(), "", true) as DragPreview
	if drag_controller == null:
		drag_controller = _mount_child(BentoDragController.new()) as BentoDragController
	drag_controller.bind(simulator, grid_view, tray_views, drag_preview)
	if not drag_controller.move_applied.is_connected(_on_move_applied):
		drag_controller.move_applied.connect(_on_move_applied)
	top_highway_panel = top_highway_panel if top_highway_panel != null else get_node_or_null("%TopHighwayPanel") as ColorRect
	if top_highway_panel != null:
		if highway_viewport == null:
			highway_viewport = HighwayViewport.new()
			highway_viewport.name = "HighwayViewport"
			highway_viewport.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			top_highway_panel.add_child(highway_viewport)
			top_highway_panel.move_child(highway_viewport, 0)
			highway_viewport.ensure_children()
		var highway_label: Label = top_highway_panel.get_node_or_null("HighwayLabel") as Label
		if highway_label != null:
			highway_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			highway_label.offset_top = 96.0
			highway_label.visible = false
	if highway_viewport != null:
		highway_viewport.sync_from_simulator(simulator)
	if combat_bus == null:
		combat_bus = _mount_child(CombatEventBus.new(), "CombatEventBus") as CombatEventBus
	combat_bus.bind(simulator, highway_viewport)
	combat_bus.set_chase_active(true)
	if not combat_bus.stage_state_changed.is_connected(_on_stage_state_changed):
		combat_bus.stage_state_changed.connect(_on_stage_state_changed)
	if hazard_controller == null:
		hazard_controller = _mount_child(BossHazardController.new(), "BossHazardController") as BossHazardController
	hazard_controller.bind(simulator, combat_bus, highway_viewport, grid_view, tray_bar, feedback_layer)
	if juice_fx == null:
		juice_fx = _mount_child(JuiceFxLayer.new(), "JuiceFxLayer", true) as JuiceFxLayer
	juice_fx.set_recoil_target(highway_viewport)
	juice_fx.clear_all()
	combat_bus.bind_juice(juice_fx)
	if audio_manager == null:
		audio_manager = _mount_child(AudioHapticsManager.new(), "AudioHapticsManager") as AudioHapticsManager
	audio_manager.apply_settings(session.settings)
	combat_bus.bind_audio(audio_manager)
	if flow_overlay == null:
		flow_overlay = _mount_child(GameFlowOverlay.new(), "GameFlowOverlay", true) as GameFlowOverlay
		flow_overlay.play_requested.connect(open_stage_map)
		for sig: String in ["stage_selected", "retry_requested", "next_stage_requested"]:
			flow_overlay.connect(sig, start_stage)
		flow_overlay.map_requested.connect(open_stage_map)
		flow_overlay.garage_requested.connect(open_garage)
		flow_overlay.upgrade_purchased.connect(_on_upgrade_purchased)
		flow_overlay.mute_toggled.connect(toggle_mute)
	flow_overlay.set_muted_state(audio_manager.is_muted())
	flow_overlay.show_gameplay()
	refresh_bento_views()

func _mount_child(node: Node, node_name: String = "", full_rect: bool = false) -> Node:
	if not node_name.is_empty():
		node.name = node_name
	if full_rect and node is Control:
		(node as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(node)
	return node

func open_title_screen() -> void:
	if combat_bus != null:
		combat_bus.set_chase_active(false)
	if flow_overlay != null:
		flow_overlay.show_title()

func open_stage_map() -> void:
	if combat_bus != null:
		combat_bus.set_chase_active(false)
	if flow_overlay != null:
		flow_overlay.show_stage_map(session)

func open_garage() -> void:
	if combat_bus != null:
		combat_bus.set_chase_active(false)
	if flow_overlay != null:
		flow_overlay.show_garage(session)

func _on_upgrade_purchased(upgrade_id: String) -> void:
	var res: Dictionary = session.purchase_upgrade(upgrade_id)
	if bool(res.get("purchased", false)):
		SaveManager.save_session(session, save_path)
	if flow_overlay != null:
		flow_overlay.show_garage(session)

func start_stage(stage_id: int) -> void:
	setup_bento_views(stage_id)
	if feedback_layer != null:
		feedback_layer.clear_all()
	if audio_manager != null:
		audio_manager.start_bgm()

func toggle_mute() -> bool:
	if audio_manager == null:
		return false
	var muted: bool = audio_manager.toggle_mute()
	session.settings["muted"] = muted
	SaveManager.save_session(session, save_path)
	if flow_overlay != null:
		flow_overlay.set_muted_state(muted)
		var st: int = flow_overlay.get_screen_state()
		if st == GameFlowOverlay.ScreenState.TITLE:
			flow_overlay.show_title()
		elif st == GameFlowOverlay.ScreenState.STAGE_MAP:
			flow_overlay.show_stage_map(session)
	return muted

func _on_stage_state_changed(new_state: int) -> void:
	if combat_bus != null:
		combat_bus.set_chase_active(false)
	if flow_overlay == null or simulator == null:
		return
	if new_state == StageSimulator.RunState.VICTORY:
		var summary: Dictionary = session.record_victory(current_stage_id, simulator.get_distance_ratio())
		SaveManager.save_session(session, save_path)
		flow_overlay.show_victory(current_stage_id, summary)
	elif new_state == StageSimulator.RunState.DEFEAT_CAUGHT or new_state == StageSimulator.RunState.DEFEAT_DEAD_BOARD:
		flow_overlay.show_defeat(current_stage_id, new_state)

func _on_move_applied(result: Dictionary) -> void:
	if combat_bus != null:
		combat_bus.on_grid_move_applied(result)
	elif highway_viewport != null:
		highway_viewport.sync_from_simulator(simulator)
	if hazard_controller != null:
		hazard_controller.on_move_applied(result)
	refresh_bento_views()
	if int(result.get("lines_cleared", 0)) > 0 and feedback_layer != null and grid_view != null:
		var cleared: Array = result.get("cleared_cells", [])
		feedback_layer.spawn_clear_pop(cleared, result.get("cleared_cell_flavors", {}), grid_view)
		var center_global: Vector2 = grid_view.global_position + grid_view.size * 0.5
		if not cleared.is_empty():
			var sum_pos: Vector2 = Vector2.ZERO
			for raw_coord: Variant in cleared:
				var coord: Vector2i = raw_coord as Vector2i
				sum_pos += grid_view.global_position + grid_view.get_cell_rect(coord.y, coord.x).get_center()
			center_global = sum_pos / float(cleared.size())
		feedback_layer.spawn_floating_label(BentoFeedbackLayer.format_clear_banner(result), center_global)
	if bool(result.get("tray_refilled", false)):
		for i: int in range(tray_views.size()):
			tray_views[i].play_slide_in(float(i) * 0.05)

func refresh_bento_views() -> void:
	if simulator == null:
		return
	if grid_view != null:
		grid_view.set_board(simulator.board)
	for i: int in range(tray_views.size()):
		var piece: Dictionary = simulator.tray[i] if i < simulator.tray.size() else {}
		tray_views[i].set_piece(piece)
		var unplaceable: bool = not piece.is_empty() and not GridRules.has_any_valid_placement(simulator.board, piece)
		tray_views[i].set_dimmed(unplaceable)

func _apply_safe_area_margins() -> void:
	if safe_area_margin == null:
		return
	var margins: Dictionary = compute_safe_margins(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_size(), get_viewport_rect().size)
	for side: String in ["left", "top", "right", "bottom"]:
		safe_area_margin.add_theme_constant_override("margin_%s" % side, int(margins[side]))

static func compute_safe_margins(safe_area: Rect2i, screen_size: Vector2i, viewport_size: Vector2) -> Dictionary:
	if screen_size.x <= 0 or screen_size.y <= 0 or safe_area.size.x <= 0 or safe_area.size.y <= 0 or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}
	var sx: float = viewport_size.x / float(screen_size.x)
	var sy: float = viewport_size.y / float(screen_size.y)
	var max_h: int = int(round(viewport_size.x * 0.20))
	var max_v: int = int(round(viewport_size.y * 0.20))
	return {
		"left": clampi(int(round(float(maxi(0, safe_area.position.x)) * sx)), 0, max_h),
		"top": clampi(int(round(float(maxi(0, safe_area.position.y)) * sy)), 0, max_v),
		"right": clampi(int(round(float(maxi(0, screen_size.x - (safe_area.position.x + safe_area.size.x))) * sx)), 0, max_h),
		"bottom": clampi(int(round(float(maxi(0, screen_size.y - (safe_area.position.y + safe_area.size.y))) * sy)), 0, max_v),
	}
