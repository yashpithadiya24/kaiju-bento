class_name GridRules
extends RefCounted

const BASE_FIREPOWER_PER_LINE: float = 100.0
const MULTI_LINE_STEP: float = 0.5
const STREAK_STEP: float = 0.25
const MAX_STREAK_MULT: float = 3.0
const SAME_FLAVOR_BONUS_PER_LINE: float = 0.5
const BONUS_TILE_MULT: float = 2.0


static func can_place_piece(
	board: BoardState,
	piece: Dictionary,
	origin_row: int,
	origin_col: int
) -> bool:
	if board == null or piece.is_empty():
		return false
	var flavor: int = int(piece.get("flavor", PieceCatalog.Flavor.NONE))
	if not PieceCatalog.is_valid_flavor(flavor):
		return false
	var cells: Array = piece.get("cells", [])
	if cells.is_empty():
		return false

	for raw_offset: Variant in cells:
		var offset: Vector2i = raw_offset as Vector2i
		var r: int = origin_row + offset.y
		var c: int = origin_col + offset.x
		if not board.is_cell_empty(r, c):
			return false
	return true


static func has_any_valid_placement(board: BoardState, piece: Dictionary) -> bool:
	if board == null or piece.is_empty():
		return false
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if can_place_piece(board, piece, r, c):
				return true
	return false


static func preview_clears(
	board: BoardState,
	piece: Dictionary,
	origin_row: int,
	origin_col: int
) -> Dictionary:
	if not can_place_piece(board, piece, origin_row, origin_col):
		return {"valid": false, "rows": [] as Array[int], "cols": [] as Array[int]}

	var sim: BoardState = board.clone()
	var flavor: int = int(piece["flavor"])
	for raw_offset: Variant in piece["cells"]:
		var offset: Vector2i = raw_offset as Vector2i
		sim.set_cell(origin_row + offset.y, origin_col + offset.x, flavor)

	return {
		"valid": true,
		"rows": _find_full_rows(sim),
		"cols": _find_full_cols(sim),
	}


static func place_piece(
	board: BoardState,
	piece: Dictionary,
	origin_row: int,
	origin_col: int,
	current_streak: int = 0,
	cannon_power_mult: float = 1.0,
	broth_heat_bonus: float = 0.0
) -> Dictionary:
	if not can_place_piece(board, piece, origin_row, origin_col):
		return _invalid_result(current_streak)

	var flavor: int = int(piece["flavor"])
	var placed_cells: Array[Vector2i] = []
	for raw_offset: Variant in piece["cells"]:
		var offset: Vector2i = raw_offset as Vector2i
		var r: int = origin_row + offset.y
		var c: int = origin_col + offset.x
		board.set_cell(r, c, flavor)
		placed_cells.append(Vector2i(c, r))

	var cleared_rows: Array[int] = _find_full_rows(board)
	var cleared_cols: Array[int] = _find_full_cols(board)
	var lines_cleared: int = cleared_rows.size() + cleared_cols.size()

	var same_flavor_lines: int = 0
	for r: int in cleared_rows:
		if _is_uniform_flavor(board.get_row_values(r)):
			same_flavor_lines += 1
	for c: int in cleared_cols:
		if _is_uniform_flavor(board.get_col_values(c)):
			same_flavor_lines += 1

	var cleared_map: Dictionary = {}
	for r: int in cleared_rows:
		for c: int in range(BoardState.GRID_SIZE):
			cleared_map[Vector2i(c, r)] = true
	for c: int in cleared_cols:
		for r: int in range(BoardState.GRID_SIZE):
			cleared_map[Vector2i(c, r)] = true

	var cleared_cells: Array[Vector2i] = []
	var bonus_triggered: bool = false
	for coord: Vector2i in cleared_map.keys():
		cleared_cells.append(coord)
		if board.is_cell_bonus(coord.y, coord.x):
			bonus_triggered = true

	for coord: Vector2i in cleared_cells:
		board.set_cell(coord.y, coord.x, BoardState.EMPTY_CELL)
		board.set_cell_bonus(coord.y, coord.x, false)

	var thawed_cells: Array[Vector2i] = _thaw_adjacent_frozen(board, cleared_cells)

	var new_streak: int = 0
	var multi_line_mult: float = 1.0
	var streak_mult: float = 1.0
	var flavor_synergy_mult: float = 1.0
	var base_firepower: float = 0.0
	var total_firepower: int = 0

	if lines_cleared > 0:
		new_streak = maxi(0, current_streak) + 1
		base_firepower = float(lines_cleared) * BASE_FIREPOWER_PER_LINE
		multi_line_mult = 1.0 + float(lines_cleared - 1) * MULTI_LINE_STEP
		streak_mult = minf(MAX_STREAK_MULT, 1.0 + float(new_streak - 1) * STREAK_STEP)
		flavor_synergy_mult = 1.0 + float(same_flavor_lines) * (SAME_FLAVOR_BONUS_PER_LINE + maxf(0.0, broth_heat_bonus))
		var bonus_mult: float = BONUS_TILE_MULT if bonus_triggered else 1.0
		var raw_fp: float = base_firepower * multi_line_mult * streak_mult * flavor_synergy_mult * maxf(0.1, cannon_power_mult) * bonus_mult
		total_firepower = int(round(raw_fp))

	return {
		"placed": true,
		"placed_cells": placed_cells,
		"cleared_rows": cleared_rows,
		"cleared_cols": cleared_cols,
		"cleared_cells": cleared_cells,
		"lines_cleared": lines_cleared,
		"same_flavor_lines": same_flavor_lines,
		"bonus_triggered": bonus_triggered,
		"thawed_cells": thawed_cells,
		"new_streak": new_streak,
		"base_firepower": int(base_firepower),
		"multi_line_mult": multi_line_mult,
		"streak_mult": streak_mult,
		"flavor_synergy_mult": flavor_synergy_mult,
		"total_firepower": total_firepower,
	}


static func _find_full_rows(board: BoardState) -> Array[int]:
	var rows: Array[int] = []
	for r: int in range(BoardState.GRID_SIZE):
		var full: bool = true
		for c: int in range(BoardState.GRID_SIZE):
			if board.get_cell(r, c) == BoardState.EMPTY_CELL or board.is_cell_frozen(r, c):
				full = false
				break
		if full:
			rows.append(r)
	return rows


static func _find_full_cols(board: BoardState) -> Array[int]:
	var cols: Array[int] = []
	for c: int in range(BoardState.GRID_SIZE):
		var full: bool = true
		for r: int in range(BoardState.GRID_SIZE):
			if board.get_cell(r, c) == BoardState.EMPTY_CELL or board.is_cell_frozen(r, c):
				full = false
				break
		if full:
			cols.append(c)
	return cols


static func _is_uniform_flavor(values: PackedInt32Array) -> bool:
	if values.size() != BoardState.GRID_SIZE:
		return false
	var first: int = values[0]
	if not PieceCatalog.is_valid_flavor(first):
		return false
	for i: int in range(1, values.size()):
		if values[i] != first:
			return false
	return true


static func _thaw_adjacent_frozen(board: BoardState, cleared_cells: Array[Vector2i]) -> Array[Vector2i]:
	var thawed: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var seen: Dictionary = {}
	for coord: Vector2i in cleared_cells:
		for d: Vector2i in dirs:
			var nc: int = coord.x + d.x
			var nr: int = coord.y + d.y
			var key: Vector2i = Vector2i(nc, nr)
			if seen.has(key):
				continue
			if board.is_cell_frozen(nr, nc):
				board.set_cell_frozen(nr, nc, false)
				seen[key] = true
				thawed.append(key)
	return thawed


static func _invalid_result(current_streak: int) -> Dictionary:
	return {
		"placed": false,
		"placed_cells": [] as Array[Vector2i],
		"cleared_rows": [] as Array[int],
		"cleared_cols": [] as Array[int],
		"cleared_cells": [] as Array[Vector2i],
		"lines_cleared": 0,
		"same_flavor_lines": 0,
		"bonus_triggered": false,
		"thawed_cells": [] as Array[Vector2i],
		"new_streak": current_streak,
		"base_firepower": 0,
		"multi_line_mult": 1.0,
		"streak_mult": 1.0,
		"flavor_synergy_mult": 1.0,
		"total_firepower": 0,
	}
