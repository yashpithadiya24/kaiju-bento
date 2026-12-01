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
		highway_label.offset_top = 96.0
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
