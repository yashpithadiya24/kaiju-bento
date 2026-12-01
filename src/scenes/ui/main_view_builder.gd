class_name MainViewBuilder
extends RefCounted


static func ensure_grid(grid_host: ColorRect, existing: BentoGridView) -> BentoGridView:
	if grid_host == null:
		return existing
	_hide_label(grid_host, "GridLabel")
	if existing != null:
		return existing
	var gv: BentoGridView = BentoGridView.new()
	gv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid_host.add_child(gv)
	return gv


static func ensure_tray(tray_host: HBoxContainer, tray_views: Array[TraySlotView]) -> void:
	if tray_host == null or not tray_views.is_empty():
		return
	for i: int in range(tray_host.get_child_count()):
		var slot_container: Control = tray_host.get_child(i) as Control
		if slot_container == null:
			continue
		_hide_label(slot_container, "SlotLabel")
		var slot_view: TraySlotView = TraySlotView.new()
		slot_view.slot_index = i
		slot_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot_container.add_child(slot_view)
		tray_views.append(slot_view)


static func ensure_booster_bar(tray_host: HBoxContainer, existing: BoosterHudBar) -> BoosterHudBar:
	if existing != null:
		return existing
	if tray_host == null or tray_host.get_parent() == null:
		return null
	var layout: Node = tray_host.get_parent()
	var bar: BoosterHudBar = BoosterHudBar.new()
	layout.add_child(bar)
	layout.move_child(bar, tray_host.get_index())
	return bar


static func ensure_highway(top_panel: ColorRect, existing: HighwayViewport) -> HighwayViewport:
	if top_panel == null:
		return existing
	var hv: HighwayViewport = existing
	if hv == null:
		hv = HighwayViewport.new()
		hv.name = "HighwayViewport"
		hv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		top_panel.add_child(hv)
		top_panel.move_child(hv, 0)
		hv.ensure_children()
	var highway_label: Label = top_panel.get_node_or_null("HighwayLabel") as Label
	if highway_label != null:
		highway_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		highway_label.offset_top = 110.0
		highway_label.visible = false
	return hv


static func _hide_label(parent: Node, child_name: String) -> void:
	var lbl: Label = parent.get_node_or_null(child_name) as Label
	if lbl != null:
		lbl.visible = false


static func show_clear_feedback(feedback_layer: BentoFeedbackLayer, grid_view: BentoGridView, result: Dictionary) -> void:
	if int(result.get("lines_cleared", 0)) <= 0 or feedback_layer == null or grid_view == null:
		return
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


static func refresh_bento_views(sim: StageSimulator, grid_view: BentoGridView, tray_views: Array[TraySlotView]) -> void:
	if sim == null:
		return
	if grid_view != null:
		grid_view.set_board(sim.board)
	for i: int in range(tray_views.size()):
		var piece: Dictionary = sim.tray[i] if i < sim.tray.size() else {}
		tray_views[i].set_piece(piece)
		tray_views[i].set_dimmed(not piece.is_empty() and not GridRules.has_any_valid_placement(sim.board, piece))


static func apply_equipped_skin(hv: HighwayViewport, session: CampaignSession) -> void:
	if hv == null or session == null:
		return
	var skin: Dictionary = StoreCatalog.get_skin_info(session.equipped_skin)
	if hv.truck != null:
		hv.truck.skin_tint = skin.get("tint", Color.WHITE) as Color
		hv.truck.queue_redraw()
	if hv.projectiles != null:
		hv.projectiles.trail_color = skin.get("trail", Color(1.0, 0.86, 0.35, 1.0)) as Color


static func apply_booster_fx(booster_id: String, res: Dictionary, main_node: Node) -> void:
	if main_node == null:
		return
	var audio: AudioHapticsManager = main_node.get("audio_manager") as AudioHapticsManager
	if booster_id == "tray_reroll":
		main_node.call("refresh_bento_views")
		var tvs: Array = main_node.get("tray_views") as Array
		for i: int in range(tvs.size()):
			(tvs[i] as TraySlotView).play_slide_in(float(i) * 0.05)
		if audio != null:
			audio.play_sfx("snap")
	elif booster_id == "mega_bowl":
		var bus: CombatEventBus = main_node.get("combat_bus") as CombatEventBus
		if bus != null:
			bus.on_grid_move_applied(res)
	elif booster_id == "turbo_freeze":
		if audio != null:
			audio.play_sfx("clear")
		var fx: BentoFeedbackLayer = main_node.get("feedback_layer") as BentoFeedbackLayer
		var hv: HighwayViewport = main_node.get("highway_viewport") as HighwayViewport
		if fx != null and hv != null:
			fx.spawn_floating_label("CHASE FROZEN!", hv.global_position + hv.size * 0.5, Color(0.45, 0.92, 1.0, 1.0))


static func connect_once(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)


static func connect_flow_overlay(overlay: GameFlowOverlay, main_node: Node) -> void:
	if overlay == null or main_node == null:
		return
	overlay.play_requested.connect(func() -> void: main_node.call("open_stage_map"))
	overlay.quick_play_requested.connect(func() -> void: main_node.call("start_stage", main_node.get("session").unlocked_stage))
	overlay.stage_selected.connect(func(sid: int) -> void: main_node.call("start_stage", sid))
	overlay.retry_requested.connect(func(sid: int) -> void: main_node.call("_run_midgame_restart", sid))
	overlay.next_stage_requested.connect(func(sid: int) -> void: main_node.call("_run_midgame_advance", sid))
	overlay.map_requested.connect(func() -> void: main_node.call("open_stage_map"))
	overlay.garage_requested.connect(func() -> void: main_node.call("open_garage"))
	overlay.upgrade_purchased.connect(func(uid: String) -> void: main_node.call("_on_upgrade_purchased", uid))
	overlay.upgrade_ad_requested.connect(func(uid: String) -> void: main_node.call("_on_upgrade_ad_requested", uid))
	overlay.booster_purchased.connect(func(bid: String) -> void: main_node.call("_on_booster_purchased", bid))
	overlay.booster_ad_requested.connect(func(bid: String) -> void: main_node.call("_on_booster_ad_requested", bid))
	overlay.skin_selected.connect(func(sid: String) -> void: main_node.call("_on_skin_selected", sid))
	overlay.store_tab_changed.connect(func(tab: String) -> void: main_node.call("_on_store_tab_changed", tab))
	overlay.mute_toggled.connect(func() -> void: main_node.call("toggle_mute"))
	overlay.double_coins_requested.connect(func() -> void: main_node.call("_on_double_coins_requested"))
	overlay.revive_ad_requested.connect(func() -> void: main_node.call("_on_revive_ad_requested"))
	overlay.revive_coins_requested.connect(func() -> void: main_node.call("_on_revive_coins_requested"))
	overlay.endless_requested.connect(func() -> void: main_node.call("start_endless_wave", 1))
	overlay.resume_requested.connect(func() -> void: main_node.call("resume_game"))
