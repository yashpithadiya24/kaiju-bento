class_name BentoGridView
extends Control

const BOARD_PADDING: float = 12.0
const CELL_GAP: float = 6.0

var _board: BoardState = null
var _ghost_piece: Dictionary = {}
var _ghost_origin: Vector2i = Vector2i(-1, -1)
var _ghost_valid: bool = false
var _clear_rows: Array[int] = []
var _clear_cols: Array[int] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_board(board: BoardState) -> void:
	_board = board
	queue_redraw()


func get_board() -> BoardState:
	return _board


func set_ghost_preview(
	piece: Dictionary,
	origin_row: int,
	origin_col: int,
	valid: bool,
	clear_rows: Array[int] = [],
	clear_cols: Array[int] = []
) -> void:
	_ghost_piece = piece
	_ghost_origin = Vector2i(origin_col, origin_row)
	_ghost_valid = valid
	_clear_rows = clear_rows.duplicate()
	_clear_cols = clear_cols.duplicate()
	queue_redraw()


func clear_ghost_preview() -> void:
	_ghost_piece = {}
	_ghost_origin = Vector2i(-1, -1)
	_ghost_valid = false
	_clear_rows.clear()
	_clear_cols.clear()
	queue_redraw()


func get_cell_size() -> float:
	var usable: float = minf(size.x, size.y) - (BOARD_PADDING * 2.0) - (CELL_GAP * float(BoardState.GRID_SIZE - 1))
	return maxf(8.0, usable / float(BoardState.GRID_SIZE))


func _get_grid_origin() -> Vector2:
	var cell: float = get_cell_size()
	var total: float = cell * float(BoardState.GRID_SIZE) + CELL_GAP * float(BoardState.GRID_SIZE - 1)
	return (size - Vector2(total, total)) * 0.5


func get_cell_rect(row: int, col: int) -> Rect2:
	var cell: float = get_cell_size()
	var origin: Vector2 = _get_grid_origin()
	var pos: Vector2 = origin + Vector2(
		float(col) * (cell + CELL_GAP),
		float(row) * (cell + CELL_GAP)
	)
	return Rect2(pos, Vector2(cell, cell))


func local_pos_to_cell(local_pos: Vector2) -> Vector2i:
	var cell: float = get_cell_size()
	var origin: Vector2 = _get_grid_origin()
	var step: float = cell + CELL_GAP
	var rel: Vector2 = local_pos - origin
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	var col: int = int(floor(rel.x / step))
	var row: int = int(floor(rel.y / step))
	if col < 0 or col >= BoardState.GRID_SIZE or row < 0 or row >= BoardState.GRID_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func _draw() -> void:
	var frame_box: StyleBoxFlat = FlavorPalette.make_rounded_box(
		Color(0.11, 0.15, 0.22, 1.0),
		Color(0.24, 0.31, 0.44, 1.0),
		16,
		3
	)
	draw_style_box(frame_box, Rect2(Vector2.ZERO, size))

	var empty_slot_box: StyleBoxFlat = FlavorPalette.make_rounded_box(
		Color(0.16, 0.21, 0.30, 1.0),
		Color(0.21, 0.27, 0.38, 1.0),
		8,
		1
	)

	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			var rect: Rect2 = get_cell_rect(r, c)
			draw_style_box(empty_slot_box, rect)
			if _board == null:
				continue
			var flv: int = _board.get_cell(r, c)
			var frozen: bool = _board.is_cell_frozen(r, c)
			var bonus: bool = _board.is_cell_bonus(r, c)
			if flv != BoardState.EMPTY_CELL or frozen:
				FlavorPalette.draw_tile(self, rect, flv, frozen, bonus, 1.0)

	# Ghost preview (for Sub-Phase 2.2)
	if not _ghost_piece.is_empty():
		var g_flavor: int = int(_ghost_piece.get("flavor", PieceCatalog.Flavor.BROTH))
		var g_cells: Array = _ghost_piece.get("cells", [])
		for raw_off: Variant in g_cells:
			var off: Vector2i = raw_off as Vector2i
			var r: int = _ghost_origin.y + off.y
			var c: int = _ghost_origin.x + off.x
			if r >= 0 and r < BoardState.GRID_SIZE and c >= 0 and c < BoardState.GRID_SIZE:
				var rect: Rect2 = get_cell_rect(r, c)
				if _ghost_valid:
					FlavorPalette.draw_tile(self, rect, g_flavor, false, false, 0.48)
				else:
					draw_style_box(
						FlavorPalette.make_rounded_box(Color(0.90, 0.20, 0.25, 0.35), Color(1.0, 0.35, 0.35, 0.8), 8, 2),
						rect
					)

	# Highlight rows/cols about to clear
	if _ghost_valid and (not _clear_rows.is_empty() or not _clear_cols.is_empty()):
		var glow_box: StyleBoxFlat = FlavorPalette.make_rounded_box(
			Color(1.0, 0.90, 0.35, 0.18),
			Color(1.0, 0.92, 0.40, 0.95),
			8,
			3
		)
		for r: int in _clear_rows:
			for c: int in range(BoardState.GRID_SIZE):
				draw_style_box(glow_box, get_cell_rect(r, c))
		for c: int in _clear_cols:
			for r: int in range(BoardState.GRID_SIZE):
				draw_style_box(glow_box, get_cell_rect(r, c))
