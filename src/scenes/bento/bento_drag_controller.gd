class_name BentoDragController
extends Node

signal move_applied(result: Dictionary)
signal drag_cancelled(slot_index: int)

const THUMB_OFFSET_Y: float = DragPreview.THUMB_OFFSET_Y
const MAGNETIC_SEARCH_RADIUS: int = 1
const MAGNETIC_MAX_CELL_DIST: float = 0.85

var simulator: StageSimulator = null
var grid_view: BentoGridView = null
var tray_views: Array[TraySlotView] = []
var drag_preview: DragPreview = null

var _dragging_slot: int = -1
var _active_touch_index: int = -1
var _dragging_via_mouse: bool = false
var _last_snap: Dictionary = {"found": false, "valid": false, "row": -1, "col": -1}


func bind(
	sim: StageSimulator,
	grid: BentoGridView,
	trays: Array[TraySlotView],
	preview: DragPreview
) -> void:
	simulator = sim
	grid_view = grid
	tray_views = trays
	drag_preview = preview


func is_dragging() -> bool:
	return _dragging_slot >= 0


func get_dragging_slot() -> int:
	return _dragging_slot


func get_last_snap() -> Dictionary:
	return _last_snap


func _input(event: InputEvent) -> void:
	if simulator == null or simulator.is_finished():
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed and not is_dragging():
			var slot: int = _hit_test_tray_slot(touch.position)
			if slot >= 0 and begin_drag(slot, touch.position):
				_active_touch_index = touch.index
				_dragging_via_mouse = false
		elif not touch.pressed and is_dragging() and touch.index == _active_touch_index:
			end_drag(touch.position)
			_active_touch_index = -1
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if is_dragging() and drag.index == _active_touch_index:
			update_drag(drag.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed and not is_dragging() and _active_touch_index == -1:
			var slot: int = _hit_test_tray_slot(mb.position)
			if slot >= 0 and begin_drag(slot, mb.position):
				_dragging_via_mouse = true
		elif not mb.pressed and is_dragging() and _dragging_via_mouse:
			end_drag(mb.position)
			_dragging_via_mouse = false
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if is_dragging() and _dragging_via_mouse:
			update_drag(mm.position)


func begin_drag(slot_index: int, global_pos: Vector2) -> bool:
	if simulator == null or grid_view == null or drag_preview == null:
		return false
	if slot_index < 0 or slot_index >= tray_views.size():
		return false
	var piece: Dictionary = simulator.tray[slot_index]
	if piece.is_empty():
		return false

	_dragging_slot = slot_index
	tray_views[slot_index].set_dimmed(true)
	drag_preview.start_drag(piece, grid_view.get_cell_size(), global_pos)
	update_drag(global_pos)
	return true


func update_drag(global_pos: Vector2) -> Dictionary:
	if not is_dragging() or simulator == null or grid_view == null or drag_preview == null:
		return {"found": false, "valid": false, "row": -1, "col": -1}

	var piece: Dictionary = simulator.tray[_dragging_slot]
	drag_preview.update_position(global_pos)

	var lifted_global: Vector2 = global_pos + Vector2(0.0, THUMB_OFFSET_Y)
	var local_in_grid: Vector2 = lifted_global - grid_view.global_position
	_last_snap = compute_snapped_origin(simulator.board, grid_view, piece, local_in_grid)

	if bool(_last_snap["found"]):
		var row: int = int(_last_snap["row"])
		var col: int = int(_last_snap["col"])
		var valid: bool = bool(_last_snap["valid"])
		if valid:
			var preview: Dictionary = GridRules.preview_clears(simulator.board, piece, row, col)
			var clear_rows: Array[int] = preview["rows"] as Array[int]
			var clear_cols: Array[int] = preview["cols"] as Array[int]
			grid_view.set_ghost_preview(piece, row, col, true, clear_rows, clear_cols)
		else:
			grid_view.set_ghost_preview(piece, row, col, false)
	else:
		grid_view.clear_ghost_preview()

	return _last_snap


func end_drag(global_pos: Vector2) -> Dictionary:
	if not is_dragging():
		return {"placed": false}

	update_drag(global_pos)
	var slot: int = _dragging_slot
	var snap: Dictionary = _last_snap.duplicate()

	_dragging_slot = -1
	_last_snap = {"found": false, "valid": false, "row": -1, "col": -1}
	drag_preview.end_drag()
	grid_view.clear_ghost_preview()

	if bool(snap["found"]) and bool(snap["valid"]):
		var pre_board: BoardState = simulator.board.clone()
		var placed_piece: Dictionary = simulator.tray[slot]
		var result: Dictionary = simulator.apply_move(slot, int(snap["row"]), int(snap["col"]))
		if bool(result.get("placed", false)):
			if int(result.get("lines_cleared", 0)) > 0:
				var cleared_flavors: Dictionary = {}
				var fallback_flavor: int = int(placed_piece.get("flavor", PieceCatalog.Flavor.BROTH))
				for raw_coord: Variant in result.get("cleared_cells", []):
					var coord: Vector2i = raw_coord as Vector2i
					var flv: int = pre_board.get_cell(coord.y, coord.x)
					if not PieceCatalog.is_valid_flavor(flv):
						flv = fallback_flavor
					cleared_flavors[coord] = flv
				result["cleared_cell_flavors"] = cleared_flavors
			move_applied.emit(result)
			return result

	if slot >= 0 and slot < tray_views.size():
		tray_views[slot].set_dimmed(false)
	drag_cancelled.emit(slot)
	return {"placed": false}


func _hit_test_tray_slot(global_pos: Vector2) -> int:
	for i: int in range(tray_views.size()):
		var sv: TraySlotView = tray_views[i]
		if sv != null and sv.has_piece() and sv.get_global_rect().has_point(global_pos):
			return i
	return -1


static func compute_snapped_origin(
	board: BoardState,
	grid: BentoGridView,
	piece: Dictionary,
	local_center_in_grid: Vector2
) -> Dictionary:
	if board == null or grid == null or piece.is_empty():
		return {"found": false, "valid": false, "row": -1, "col": -1}

	var bounds: Vector2i = piece.get("size", Vector2i.ONE) as Vector2i
	var cell_size: float = grid.get_cell_size()
	var step: float = cell_size + BentoGridView.CELL_GAP
	var top_left_rect: Rect2 = grid.get_cell_rect(0, 0)
	var grid_origin: Vector2 = top_left_rect.position

	# Convert lifted piece center to ideal floating-point origin (col, row)
	var half_span: Vector2 = Vector2(
		(float(bounds.x) * cell_size + float(bounds.x - 1) * BentoGridView.CELL_GAP) * 0.5,
		(float(bounds.y) * cell_size + float(bounds.y - 1) * BentoGridView.CELL_GAP) * 0.5
	)
	var ideal_top_left: Vector2 = local_center_in_grid - half_span
	var base_col: int = int(round((ideal_top_left.x - grid_origin.x) / step))
	var base_row: int = int(round((ideal_top_left.y - grid_origin.y) / step))

	if GridRules.can_place_piece(board, piece, base_row, base_col):
		return {"found": true, "valid": true, "row": base_row, "col": base_col}

	# Magnetic snap: search nearby 3x3 origin offsets for closest valid fit
	var max_dist: float = cell_size * MAGNETIC_MAX_CELL_DIST
	var best_dist: float = INF
	var best_row: int = -1
	var best_col: int = -1

	for dr: int in range(-MAGNETIC_SEARCH_RADIUS, MAGNETIC_SEARCH_RADIUS + 1):
		for dc: int in range(-MAGNETIC_SEARCH_RADIUS, MAGNETIC_SEARCH_RADIUS + 1):
			if dr == 0 and dc == 0:
				continue
			var r: int = base_row + dr
			var c: int = base_col + dc
			if not GridRules.can_place_piece(board, piece, r, c):
				continue
			var candidate_top_left: Vector2 = grid.get_cell_rect(r, c).position
			var candidate_center: Vector2 = candidate_top_left + half_span
			var dist: float = candidate_center.distance_to(local_center_in_grid)
			if dist <= max_dist and dist < best_dist:
				best_dist = dist
				best_row = r
				best_col = c

	if best_row >= 0:
		return {"found": true, "valid": true, "row": best_row, "col": best_col}

	# Check if piece still overlaps the board visually (show red invalid ghost) or is outside (cancel)
	var overlaps_board: bool = false
	for raw_off: Variant in piece.get("cells", []):
		var off: Vector2i = raw_off as Vector2i
		if board.is_in_bounds(base_row + off.y, base_col + off.x):
			overlaps_board = true
			break

	if overlaps_board:
		return {"found": true, "valid": false, "row": base_row, "col": base_col}
	return {"found": false, "valid": false, "row": -1, "col": -1}
