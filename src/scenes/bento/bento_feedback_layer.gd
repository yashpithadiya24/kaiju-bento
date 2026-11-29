class_name BentoFeedbackLayer
extends Control

const POP_DURATION: float = 0.24
const LABEL_DURATION: float = 0.75
const LABEL_RISE_PX: float = 72.0

var _pops: Array[Dictionary] = []
var _labels: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 15


func _process(delta: float) -> void:
	if _pops.is_empty() and _labels.is_empty():
		return
	step_effects(delta)


func step_effects(delta: float) -> void:
	if delta <= 0.0:
		return

	var next_pops: Array[Dictionary] = []
	for p: Dictionary in _pops:
		var t: float = float(p["elapsed"]) + delta
		if t < float(p["duration"]):
			p["elapsed"] = t
			next_pops.append(p)
	_pops = next_pops

	var next_labels: Array[Dictionary] = []
	for lbl: Dictionary in _labels:
		var t: float = float(lbl["elapsed"]) + delta
		if t < float(lbl["duration"]):
			lbl["elapsed"] = t
			next_labels.append(lbl)
	_labels = next_labels
	queue_redraw()


func spawn_clear_pop(
	cleared_cells: Array,
	cell_flavors: Dictionary,
	grid_view: BentoGridView
) -> void:
	if grid_view == null:
		return
	for raw_coord: Variant in cleared_cells:
		var coord: Vector2i = raw_coord as Vector2i
		var cell_rect: Rect2 = grid_view.get_cell_rect(coord.y, coord.x)
		var local_rect: Rect2 = Rect2(
			(grid_view.global_position + cell_rect.position) - global_position,
			cell_rect.size
		)
		var flv: int = int(cell_flavors.get(coord, PieceCatalog.Flavor.BROTH))
		_pops.append({
			"rect": local_rect,
			"flavor": flv,
			"elapsed": 0.0,
			"duration": POP_DURATION,
		})
	queue_redraw()


func spawn_floating_label(
	text: String,
	global_pos: Vector2,
	color: Color = Color(1.0, 0.92, 0.35, 1.0)
) -> void:
	if text.is_empty():
		return
	_labels.append({
		"text": text,
		"pos": global_pos - global_position,
		"elapsed": 0.0,
		"duration": LABEL_DURATION,
		"color": color,
	})
	queue_redraw()


func get_active_pop_count() -> int:
	return _pops.size()


func get_active_label_count() -> int:
	return _labels.size()


func clear_all() -> void:
	_pops.clear()
	_labels.clear()
	queue_redraw()


static func format_clear_banner(result: Dictionary) -> String:
	var fp: int = int(result.get("total_firepower", 0))
	if fp <= 0:
		return ""
	var parts: Array[String] = ["+%d FP" % fp]
	var lines: int = int(result.get("lines_cleared", 0))
	if lines >= 2:
		parts.append("%dx CLEAR!" % lines)
	var streak: int = int(result.get("new_streak", 0))
	if streak >= 2:
		parts.append("STREAK x%d" % streak)
	if int(result.get("same_flavor_lines", 0)) >= 1:
		parts.append("PURE FLAVOR!")
	return " • ".join(parts)


func _draw() -> void:
	for p: Dictionary in _pops:
		var t: float = clampf(float(p["elapsed"]) / float(p["duration"]), 0.0, 1.0)
		var rect: Rect2 = p["rect"] as Rect2
		var scale_f: float = 1.0 + 0.18 * sin(t * PI) if t < 0.35 else lerpf(1.12, 0.0, (t - 0.35) / 0.65)
		scale_f = maxf(0.05, scale_f)
		var scaled_size: Vector2 = rect.size * scale_f
		var scaled_rect: Rect2 = Rect2(rect.get_center() - scaled_size * 0.5, scaled_size)
		var alpha: float = clampf(1.0 - t * 0.95, 0.0, 1.0)
		FlavorPalette.draw_tile(self, scaled_rect, int(p["flavor"]), false, false, alpha)
		var ring_r: float = rect.size.x * (0.45 + 0.35 * t)
		draw_arc(rect.get_center(), ring_r, 0.0, TAU, 20, Color(1.0, 0.94, 0.50, alpha * 0.8), 3.0, true)

	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var font_size: int = 34
	for lbl: Dictionary in _labels:
		var t: float = clampf(float(lbl["elapsed"]) / float(lbl["duration"]), 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
		var pos: Vector2 = (lbl["pos"] as Vector2) + Vector2(0.0, -LABEL_RISE_PX * ease_t)
		var alpha: float = clampf(1.0 - maxf(0.0, (t - 0.55) / 0.45), 0.0, 1.0)
		var col: Color = lbl["color"] as Color
		col.a *= alpha
		var shadow_col: Color = Color(0.05, 0.06, 0.10, 0.85 * alpha)
		var text: String = str(lbl["text"])
		var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var draw_pos: Vector2 = Vector2(pos.x - text_size.x * 0.5, pos.y)
		draw_string(font, draw_pos + Vector2(2.0, 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shadow_col)
		draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
