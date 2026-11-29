class_name TraySlotView
extends Control

const SLOT_PADDING: float = 16.0
const TILE_GAP: float = 4.0
const SLIDE_DURATION: float = 0.24
const SLIDE_START_OFFSET_Y: float = 90.0

var slot_index: int = 0
var _piece: Dictionary = {}
var _dimmed: bool = false
var _slide_active: bool = false
var _slide_delay: float = 0.0
var _slide_elapsed: float = 0.0
var _slide_offset_y: float = 0.0
var _slide_alpha: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(delta: float) -> void:
	if _slide_active:
		step_animation(delta)


func play_slide_in(delay: float = 0.0) -> void:
	_slide_active = true
	_slide_delay = maxf(0.0, delay)
	_slide_elapsed = 0.0
	_slide_offset_y = SLIDE_START_OFFSET_Y
	_slide_alpha = 0.0
	queue_redraw()


func step_animation(delta: float) -> void:
	if not _slide_active or delta <= 0.0:
		return
	var dt: float = delta
	if _slide_delay > 0.0:
		if dt <= _slide_delay:
			_slide_delay -= dt
			return
		dt -= _slide_delay
		_slide_delay = 0.0

	_slide_elapsed += dt
	if _slide_elapsed >= SLIDE_DURATION:
		_slide_active = false
		_slide_offset_y = 0.0
		_slide_alpha = 1.0
	else:
		var p: float = clampf(_slide_elapsed / SLIDE_DURATION, 0.0, 1.0)
		var ease_p: float = 1.0 - pow(1.0 - p, 3.0)
		_slide_offset_y = lerpf(SLIDE_START_OFFSET_Y, 0.0, ease_p)
		_slide_alpha = ease_p
	queue_redraw()


func is_animating_slide() -> bool:
	return _slide_active


func get_slide_offset_y() -> float:
	return _slide_offset_y


func set_piece(piece: Dictionary) -> void:
	_piece = piece.duplicate(true)
	queue_redraw()


func get_piece() -> Dictionary:
	return _piece


func has_piece() -> bool:
	return not _piece.is_empty()


func set_dimmed(dimmed: bool) -> void:
	_dimmed = dimmed
	queue_redraw()


func is_dimmed() -> bool:
	return _dimmed


func _draw() -> void:
	var bg_box: StyleBoxFlat = FlavorPalette.make_rounded_box(
		Color(0.14, 0.19, 0.27, 1.0),
		Color(0.24, 0.31, 0.44, 1.0),
		12,
		2
	)
	draw_style_box(bg_box, Rect2(Vector2.ZERO, size))

	if _piece.is_empty():
		return

	var cells: Array = _piece.get("cells", [])
	var bounds: Vector2i = _piece.get("size", Vector2i.ONE) as Vector2i
	var flavor: int = int(_piece.get("flavor", PieceCatalog.Flavor.BROTH))
	if cells.is_empty() or bounds.x <= 0 or bounds.y <= 0:
		return

	var avail: Vector2 = Vector2(
		maxf(16.0, size.x - SLOT_PADDING * 2.0),
		maxf(16.0, size.y - SLOT_PADDING * 2.0)
	)
	var max_cell_x: float = (avail.x - TILE_GAP * float(bounds.x - 1)) / float(bounds.x)
	var max_cell_y: float = (avail.y - TILE_GAP * float(bounds.y - 1)) / float(bounds.y)
	var tile_size: float = clampf(minf(max_cell_x, max_cell_y), 12.0, 56.0)

	var total_w: float = float(bounds.x) * tile_size + float(bounds.x - 1) * TILE_GAP
	var total_h: float = float(bounds.y) * tile_size + float(bounds.y - 1) * TILE_GAP
	var origin: Vector2 = (size - Vector2(total_w, total_h)) * 0.5
	origin.y += _slide_offset_y
	var alpha: float = (0.35 if _dimmed else 1.0) * _slide_alpha

	for raw_off: Variant in cells:
		var off: Vector2i = raw_off as Vector2i
		var pos: Vector2 = origin + Vector2(
			float(off.x) * (tile_size + TILE_GAP),
			float(off.y) * (tile_size + TILE_GAP)
		)
		FlavorPalette.draw_tile(self, Rect2(pos, Vector2(tile_size, tile_size)), flavor, false, false, alpha)
