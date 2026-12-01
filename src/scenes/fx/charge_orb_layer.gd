class_name ChargeOrbLayer
extends Control

const ORB_DURATION: float = 0.34
const RIBBON_DURATION: float = 0.90
const MAX_ORBS_PER_CLEAR: int = 8

var _orbs: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _ribbons: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 26


func _process(delta: float) -> void:
	if _orbs.is_empty() and _flashes.is_empty() and _ribbons.is_empty():
		return
	step_orbs(delta)


func spawn_tile_to_cannon_orbs(
	cleared_cells: Array,
	cell_flavors: Dictionary,
	grid_view: BentoGridView,
	muzzle_global: Vector2
) -> int:
	if grid_view == null or cleared_cells.is_empty():
		return 0
	var target_local: Vector2 = muzzle_global - global_position
	var count: int = mini(cleared_cells.size(), MAX_ORBS_PER_CLEAR)
	for i: int in range(count):
		var coord: Vector2i = cleared_cells[i] as Vector2i
		var cell_center: Vector2 = (grid_view.global_position + grid_view.get_cell_rect(coord.y, coord.x).get_center()) - global_position
		var mid: Vector2 = cell_center.lerp(target_local, 0.5) + Vector2(float((i % 3) - 1) * 65.0, -90.0)
		var flv: int = int(cell_flavors.get(coord, PieceCatalog.Flavor.BROTH))
		_orbs.append({
			"p0": cell_center,
			"p1": mid,
			"p2": target_local,
			"pos": cell_center,
			"color": FlavorPalette.get_flavor_color(flv),
			"delay": float(i) * 0.025,
			"elapsed": 0.0,
			"duration": ORB_DURATION,
		})
	queue_redraw()
	return count


func spawn_extruded_ribbon(
	text: String,
	global_pos: Vector2,
	accent_color: Color = Color(1.0, 0.86, 0.22, 1.0)
) -> void:
	if text.is_empty():
		return
	_ribbons.append({
		"text": text,
		"pos": global_pos - global_position,
		"color": accent_color,
		"elapsed": 0.0,
		"duration": RIBBON_DURATION,
	})
	queue_redraw()


func step_orbs(delta: float) -> void:
	if delta <= 0.0:
		return

	var next_orbs: Array[Dictionary] = []
	for orb: Dictionary in _orbs:
		var d: float = float(orb["delay"])
		if d > 0.0:
			var rem: float = delta - d
			if rem <= 0.0:
				orb["delay"] = d - delta
				next_orbs.append(orb)
				continue
			orb["delay"] = 0.0
			orb["elapsed"] = float(orb["elapsed"]) + rem
		else:
			orb["elapsed"] = float(orb["elapsed"]) + delta

		var t: float = clampf(float(orb["elapsed"]) / float(orb["duration"]), 0.0, 1.0)
		var p0: Vector2 = orb["p0"] as Vector2
		var p1: Vector2 = orb["p1"] as Vector2
		var p2: Vector2 = orb["p2"] as Vector2
		orb["pos"] = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		if t >= 1.0:
			_flashes.append({"pos": p2, "color": orb["color"], "elapsed": 0.0, "duration": 0.20})
		else:
			next_orbs.append(orb)
	_orbs = next_orbs

	var next_flashes: Array[Dictionary] = []
	for fl: Dictionary in _flashes:
		var ft: float = float(fl["elapsed"]) + delta
		if ft < float(fl["duration"]):
			fl["elapsed"] = ft
			next_flashes.append(fl)
	_flashes = next_flashes

	var next_ribbons: Array[Dictionary] = []
	for rb: Dictionary in _ribbons:
		var rt: float = float(rb["elapsed"]) + delta
		if rt < float(rb["duration"]):
			rb["elapsed"] = rt
			next_ribbons.append(rb)
	_ribbons = next_ribbons
	queue_redraw()


func get_active_orb_count() -> int:
	return _orbs.size()


func get_active_ribbon_count() -> int:
	return _ribbons.size()


func clear_all() -> void:
	_orbs.clear()
	_flashes.clear()
	_ribbons.clear()
	queue_redraw()


func _draw() -> void:
	for orb: Dictionary in _orbs:
		if float(orb["delay"]) > 0.0:
			continue
		var pos: Vector2 = orb["pos"] as Vector2
		var col: Color = orb["color"] as Color
		draw_circle(pos + Vector2(3.0, 5.0), 13.0, Color(0.0, 0.0, 0.0, 0.32))
		draw_circle(pos, 15.0, Color(col.r, col.g, col.b, 0.42))
		draw_circle(pos, 10.0, col)
		draw_circle(pos + Vector2(-3.0, -3.0), 4.0, Color(1.0, 1.0, 1.0, 0.90))

	for fl: Dictionary in _flashes:
		var t: float = clampf(float(fl["elapsed"]) / float(fl["duration"]), 0.0, 1.0)
		var col: Color = fl["color"] as Color
		col.a = 1.0 - t
		draw_arc(fl["pos"] as Vector2, 10.0 + t * 34.0, 0.0, TAU, 18, col, 4.0, true)

	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return
	for rb: Dictionary in _ribbons:
		var t: float = clampf(float(rb["elapsed"]) / float(rb["duration"]), 0.0, 1.0)
		var pop: float = lerpf(0.45, 1.15, clampf(t / 0.16, 0.0, 1.0)) if t < 0.16 else lerpf(1.15, 1.0, clampf((t - 0.16) / 0.16, 0.0, 1.0))
		var alpha: float = clampf(1.0 - maxf(0.0, (t - 0.65) / 0.35), 0.0, 1.0)
		var txt: String = str(rb["text"])
		var fsize: int = int(round(36.0 * pop))
		var ts: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var c: Vector2 = (rb["pos"] as Vector2) + Vector2(0.0, -44.0 * t)
		var hw: float = ts.x * 0.5 + 34.0
		var hh: float = ts.y * 0.55 + 14.0
		var accent: Color = rb["color"] as Color
		accent.a *= alpha
		# 3D perspective depth extrusion (4 stacked offset parallelogram layers)
		for depth: int in range(4, 0, -1):
			var off: Vector2 = Vector2(float(depth) * 2.5, float(depth) * 3.0)
			var pts_d: PackedVector2Array = PackedVector2Array([
				c + Vector2(-hw + 12.0, -hh) + off,
				c + Vector2(hw, -hh) + off,
				c + Vector2(hw - 12.0, hh) + off,
				c + Vector2(-hw, hh) + off,
			])
			draw_colored_polygon(pts_d, Color(0.04, 0.05, 0.10, 0.55 * alpha))
		var pts_front: PackedVector2Array = PackedVector2Array([
			c + Vector2(-hw + 12.0, -hh),
			c + Vector2(hw, -hh),
			c + Vector2(hw - 12.0, hh),
			c + Vector2(-hw, hh),
		])
		draw_colored_polygon(pts_front, Color(0.11, 0.13, 0.22, 0.94 * alpha))
		draw_polyline(pts_front + PackedVector2Array([pts_front[0]]), accent, 3.5, true)
		var tx: float = c.x - ts.x * 0.5
		var ty: float = c.y + ts.y * 0.32
		draw_string(font, Vector2(tx + 3.0, ty + 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.0, 0.0, 0.0, 0.85 * alpha))
		draw_string(font, Vector2(tx, ty), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, accent)
