class_name BoardState
extends RefCounted

const GRID_SIZE: int = 8
const CELL_COUNT: int = GRID_SIZE * GRID_SIZE
const EMPTY_CELL: int = 0

var _cells: PackedInt32Array = PackedInt32Array()
var _frozen: PackedByteArray = PackedByteArray()
var _bonus: PackedByteArray = PackedByteArray()


func _init() -> void:
	_cells.resize(CELL_COUNT)
	_frozen.resize(CELL_COUNT)
	_bonus.resize(CELL_COUNT)
	clear_board()


func clear_board() -> void:
	_cells.fill(EMPTY_CELL)
	_frozen.fill(0)
	_bonus.fill(0)


func is_in_bounds(row: int, col: int) -> bool:
	return row >= 0 and row < GRID_SIZE and col >= 0 and col < GRID_SIZE


func _idx(row: int, col: int) -> int:
	return row * GRID_SIZE + col


func get_cell(row: int, col: int) -> int:
	if not is_in_bounds(row, col):
		return -1
	return _cells[_idx(row, col)]


func set_cell(row: int, col: int, flavor_id: int) -> bool:
	if not is_in_bounds(row, col):
		return false
	_cells[_idx(row, col)] = flavor_id
	return true


func is_cell_frozen(row: int, col: int) -> bool:
	if not is_in_bounds(row, col):
		return false
	return _frozen[_idx(row, col)] == 1


func set_cell_frozen(row: int, col: int, frozen: bool) -> bool:
	if not is_in_bounds(row, col):
		return false
	_frozen[_idx(row, col)] = 1 if frozen else 0
	return true


func is_cell_bonus(row: int, col: int) -> bool:
	if not is_in_bounds(row, col):
		return false
	return _bonus[_idx(row, col)] == 1


func set_cell_bonus(row: int, col: int, bonus: bool) -> bool:
	if not is_in_bounds(row, col):
		return false
	_bonus[_idx(row, col)] = 1 if bonus else 0
	return true


func is_cell_empty(row: int, col: int) -> bool:
	if not is_in_bounds(row, col):
		return false
	var index: int = _idx(row, col)
	return _cells[index] == EMPTY_CELL and _frozen[index] == 0


func get_occupied_count() -> int:
	var count: int = 0
	for i: int in range(CELL_COUNT):
		if _cells[i] != EMPTY_CELL:
			count += 1
	return count


func get_empty_count() -> int:
	return CELL_COUNT - get_occupied_count()


func get_row_values(row: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	if row < 0 or row >= GRID_SIZE:
		return result
	result.resize(GRID_SIZE)
	for col: int in range(GRID_SIZE):
		result[col] = _cells[_idx(row, col)]
	return result


func get_col_values(col: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	if col < 0 or col >= GRID_SIZE:
		return result
	result.resize(GRID_SIZE)
	for row: int in range(GRID_SIZE):
		result[row] = _cells[_idx(row, col)]
	return result


func clone() -> BoardState:
	var copy: BoardState = BoardState.new()
	copy._cells = _cells.duplicate()
	copy._frozen = _frozen.duplicate()
	copy._bonus = _bonus.duplicate()
	return copy
