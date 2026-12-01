class_name KeyboardBentoController
extends Node

signal move_applied(result: Dictionary)
signal pause_requested()
signal mute_requested()

var simulator: StageSimulator = null
var grid_view: BentoGridView = null
var gameplay_active: bool = true
var selected_slot: int = -1
var cursor_row: int = 3
var cursor_col: int = 3


func bind(sim: StageSimulator, gv: BentoGridView) -> void:
	simulator = sim
	grid_view = gv
	selected_slot = -1
	cursor_row = 3
	cursor_col = 3


func select_slot(idx: int) -> bool:
	if simulator == null or idx < 0 or idx >= simulator.tray.size():
		return false
	if simulator.tray[idx].is_empty():
		return false
	selected_slot = idx
	_update_preview()
	return true


func move_cursor(drow: int, dcol: int) -> Vector2i:
	cursor_row = clampi(cursor_row + drow, 0, BoardState.GRID_SIZE - 1)
	cursor_col = clampi(cursor_col + dcol, 0, BoardState.GRID_SIZE - 1)
	_update_preview()
	return Vector2i(cursor_col, cursor_row)


func confirm_place() -> Dictionary:
	if simulator == null or simulator.is_finished():
		return {"placed": false}
	if selected_slot < 0 or selected_slot >= simulator.tray.size():
		return {"placed": false}
	var placed_piece: Dictionary = simulator.tray[selected_slot]
	if placed_piece.is_empty():
		return {"placed": false}

	var pre_board: BoardState = simulator.board.clone()
	var res: Dictionary = simulator.apply_move(selected_slot, cursor_row, cursor_col)
	if bool(res.get("placed", false)):
		if int(res.get("lines_cleared", 0)) > 0:
			res["cleared_cell_flavors"] = BentoDragController._collect_cleared_flavors(
				pre_board,
				placed_piece,
				res.get("cleared_cells", [])
			)
		selected_slot = -1
		if grid_view != null:
			grid_view.clear_ghost_preview()
		move_applied.emit(res)
	return res


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_P:
		pause_requested.emit()
		return
	if ke.keycode == KEY_M:
		mute_requested.emit()
		return
	if not gameplay_active or simulator == null or simulator.is_finished():
		return
	match ke.keycode:
		KEY_1, KEY_KP_1:
			select_slot(0)
		KEY_2, KEY_KP_2:
			select_slot(1)
		KEY_3, KEY_KP_3:
			select_slot(2)
		KEY_UP, KEY_W:
			move_cursor(-1, 0)
		KEY_DOWN, KEY_S:
			move_cursor(1, 0)
		KEY_LEFT, KEY_A:
			move_cursor(0, -1)
		KEY_RIGHT, KEY_D:
			move_cursor(0, 1)
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			confirm_place()


func _update_preview() -> void:
	if simulator == null or grid_view == null:
		return
	if selected_slot < 0 or selected_slot >= simulator.tray.size():
		grid_view.clear_ghost_preview()
		return
	var piece: Dictionary = simulator.tray[selected_slot]
	if piece.is_empty():
		grid_view.clear_ghost_preview()
		return
	if GridRules.can_place_piece(simulator.board, piece, cursor_row, cursor_col):
		var preview: Dictionary = GridRules.preview_clears(simulator.board, piece, cursor_row, cursor_col)
		grid_view.set_ghost_preview(
			piece,
			cursor_row,
			cursor_col,
			true,
			preview["rows"] as Array[int],
			preview["cols"] as Array[int]
		)
	else:
		grid_view.set_ghost_preview(piece, cursor_row, cursor_col, false)
