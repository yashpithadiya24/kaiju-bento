class_name DragPreview
extends Control

const THUMB_OFFSET_Y: float = -120.0
const SHADOW_OFFSET: Vector2 = Vector2(0.0, 12.0)

var active_offset_y: float = THUMB_OFFSET_Y

var _active: bool = false
var _piece: Dictionary = {}
var _cell_size: float = 64.0
var _pointer_local: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20


func set_offset_y(offset: float) -> void:
	active_offset_y = offset
	queue_redraw()


func start_drag(piece: Dictionary, cell_size: float, global_pointer: Vector2) -> void:
	_active = true
	_piece = piece.duplicate(true)
	_cell_size = maxf(16.0, cell_size)
	update_position(global_pointer)


func update_position(global_pointer: Vector2) -> void:
	_pointer_local = global_pointer - global_position
	queue_redraw()


func end_drag() -> void:
	_active = false
	_piece = {}
	queue_redraw()


func is_active() -> bool:
	return _active


func get_lifted_center_global() -> Vector2:
	return global_position + _pointer_local + Vector2(0.0, active_offset_y)


func _draw() -> void:
	if not _active or _piece.is_empty():
		return

	var cells: Array = _piece.get("cells", [])
	var bounds: Vector2i = _piece.get("size", Vector2i.ONE) as Vector2i
	var flavor: int = int(_piece.get("flavor", PieceCatalog.Flavor.BROTH))
	if cells.is_empty():
		return

	var gap: float = BentoGridView.CELL_GAP
	var total_w: float = float(bounds.x) * _cell_size + float(bounds.x - 1) * gap
	var total_h: float = float(bounds.y) * _cell_size + float(bounds.y - 1) * gap
	var center: Vector2 = _pointer_local + Vector2(0.0, active_offset_y)
	var origin: Vector2 = center - Vector2(total_w, total_h) * 0.5

	var shadow_box: StyleBoxFlat = FlavorPalette.make_rounded_box(
		Color(0.0, 0.0, 0.0, 0.28),
		Color(0.0, 0.0, 0.0, 0.0),
		10,
		0
	)
	for raw_off: Variant in cells:
		var off: Vector2i = raw_off as Vector2i
		var pos: Vector2 = origin + Vector2(
			float(off.x) * (_cell_size + gap),
			float(off.y) * (_cell_size + gap)
		)
		draw_style_box(shadow_box, Rect2(pos + SHADOW_OFFSET, Vector2(_cell_size, _cell_size)))

	for raw_off: Variant in cells:
		var off: Vector2i = raw_off as Vector2i
		var pos: Vector2 = origin + Vector2(
			float(off.x) * (_cell_size + gap),
			float(off.y) * (_cell_size + gap)
		)
		FlavorPalette.draw_tile(self, Rect2(pos, Vector2(_cell_size, _cell_size)), flavor, false, false, 0.94)
