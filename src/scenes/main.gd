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


func _ready() -> void:
	_apply_safe_area_margins()
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_apply_safe_area_margins):
		viewport.size_changed.connect(_apply_safe_area_margins)
	setup_bento_views(1)


func setup_bento_views(stage_id: int = 1) -> void:
	simulator = StageSimulator.new(stage_id)

	var grid_host: ColorRect = bento_grid_placeholder
	if grid_host == null:
		grid_host = get_node_or_null("%BentoGridPlaceholder") as ColorRect
	if grid_host != null:
		var grid_label: Label = grid_host.get_node_or_null("GridLabel") as Label
		if grid_label != null:
			grid_label.visible = false
		if grid_view == null:
			grid_view = BentoGridView.new()
			grid_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			grid_host.add_child(grid_view)

	var tray_host: HBoxContainer = tray_bar
	if tray_host == null:
		tray_host = get_node_or_null("%TrayBar") as HBoxContainer
	if tray_host != null and tray_views.is_empty():
		for i: int in range(tray_host.get_child_count()):
			var slot_container: Control = tray_host.get_child(i) as Control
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
		feedback_layer = BentoFeedbackLayer.new()
		feedback_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(feedback_layer)

	if drag_preview == null:
		drag_preview = DragPreview.new()
		drag_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(drag_preview)

	if drag_controller == null:
		drag_controller = BentoDragController.new()
		add_child(drag_controller)
	drag_controller.bind(simulator, grid_view, tray_views, drag_preview)
	if not drag_controller.move_applied.is_connected(_on_move_applied):
		drag_controller.move_applied.connect(_on_move_applied)

	var top_panel: ColorRect = top_highway_panel if top_highway_panel != null else get_node_or_null("%TopHighwayPanel") as ColorRect
	if top_panel != null and not top_panel.gui_input.is_connected(_on_top_panel_gui_input):
		top_panel.gui_input.connect(_on_top_panel_gui_input)

	refresh_bento_views()
	_update_phase2_hud()


func _on_top_panel_gui_input(event: InputEvent) -> void:
	if simulator == null or not simulator.is_finished():
		return
	var tapped: bool = false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tapped = true
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			tapped = true
	if tapped:
		setup_bento_views(1)
		if feedback_layer != null:
			feedback_layer.clear_all()


func _on_move_applied(result: Dictionary) -> void:
	refresh_bento_views()
	_update_phase2_hud()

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


func _update_phase2_hud() -> void:
	if simulator == null:
		return
	var top_panel: ColorRect = top_highway_panel if top_highway_panel != null else get_node_or_null("%TopHighwayPanel") as ColorRect
	if top_panel == null:
		return
	var label: Label = top_panel.get_node_or_null("HighwayLabel") as Label
	if label == null:
		return
	if simulator.is_finished():
		label.text = "BOARD FULL / STAGE CLEAR — TAP HERE TO RESET"
	else:
		label.text = "PHASE 2 SANDBOX  |  FP: %d  |  STREAK: %d" % [int(round(simulator.fullness)), simulator.streak]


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
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var viewport_size: Vector2 = get_viewport_rect().size
	var margins: Dictionary = compute_safe_margins(safe_area, screen_size, viewport_size)
	safe_area_margin.add_theme_constant_override("margin_left", int(margins["left"]))
	safe_area_margin.add_theme_constant_override("margin_top", int(margins["top"]))
	safe_area_margin.add_theme_constant_override("margin_right", int(margins["right"]))
	safe_area_margin.add_theme_constant_override("margin_bottom", int(margins["bottom"]))


static func compute_safe_margins(
	safe_area: Rect2i,
	screen_size: Vector2i,
	viewport_size: Vector2
) -> Dictionary:
	if screen_size.x <= 0 or screen_size.y <= 0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}
	if safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}

	var scale_x: float = viewport_size.x / float(screen_size.x)
	var scale_y: float = viewport_size.y / float(screen_size.y)

	var left_px: int = maxi(0, safe_area.position.x)
	var top_px: int = maxi(0, safe_area.position.y)
	var right_px: int = maxi(0, screen_size.x - (safe_area.position.x + safe_area.size.x))
	var bottom_px: int = maxi(0, screen_size.y - (safe_area.position.y + safe_area.size.y))

	return {
		"left": int(round(float(left_px) * scale_x)),
		"top": int(round(float(top_px) * scale_y)),
		"right": int(round(float(right_px) * scale_x)),
		"bottom": int(round(float(bottom_px) * scale_y)),
	}
