class_name RamenProjectileLayer
extends Control

signal bowl_impacted(payload: Dictionary)

const FLIGHT_DURATION: float = 0.42
const STAGGER_DELAY: float = 0.09
const SPLASH_DURATION: float = 0.28

var trail_color: Color = Color(1.0, 0.86, 0.35, 1.0)

var _projectiles: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10


func _process(delta: float) -> void:
	if _projectiles.is_empty() and _splashes.is_empty():
		return
	step_projectiles(delta)


func launch_volley(
	start_global: Vector2,
	target_global: Vector2,
	total_firepower: int,
	lines_cleared: int,
	flavor_id: int = PieceCatalog.Flavor.BROTH
) -> int:
	if total_firepower <= 0:
		return 0
	var count: int = clampi(lines_cleared, 1, 4)
	var base_fp: int = int(total_firepower / count)
	var remainder: int = total_firepower - (base_fp * count)
	var start_local: Vector2 = start_global - global_position
	var target_local: Vector2 = target_global - global_position

	for i: int in range(count):
		var fp: int = base_fp + (remainder if i == count - 1 else 0)
		_projectiles.append({
			"start": start_local,
			"target": target_local,
			"arc_height": 115.0 + float(i) * 18.0,
			"delay": float(i) * STAGGER_DELAY,
			"elapsed": 0.0,
			"duration": FLIGHT_DURATION,
			"firepower": fp,
			"flavor": flavor_id,
			"pos": start_local,
			"angle": 0.0,
		})

	queue_redraw()
	return count


func step_projectiles(delta: float) -> Array[Dictionary]:
	var impacts: Array[Dictionary] = []
	if delta <= 0.0:
		return impacts

	var next_splashes: Array[Dictionary] = []
	for s: Dictionary in _splashes:
		var st: float = float(s["elapsed"]) + delta
		if st < float(s["duration"]):
			s["elapsed"] = st
			next_splashes.append(s)
	_splashes = next_splashes

	var next_proj: Array[Dictionary] = []
	for p: Dictionary in _projectiles:
		var delay_left: float = float(p["delay"])
		if delay_left > 0.0:
			var rem_delta: float = delta - delay_left
			if rem_delta <= 0.0:
				p["delay"] = delay_left - delta
				next_proj.append(p)
				continue
			p["delay"] = 0.0
			p["elapsed"] = float(p["elapsed"]) + rem_delta
		else:
			p["elapsed"] = float(p["elapsed"]) + delta

		var t: float = clampf(float(p["elapsed"]) / float(p["duration"]), 0.0, 1.0)
		var start_p: Vector2 = p["start"] as Vector2
		var target_p: Vector2 = p["target"] as Vector2
		var arc_h: float = float(p["arc_height"])
		p["pos"] = _eval_parabola(start_p, target_p, arc_h, t)
		p["angle"] = t * TAU * 1.5

		if t >= 1.0:
			var payload: Dictionary = {
				"firepower": int(p["firepower"]),
				"flavor": int(p["flavor"]),
				"impact_local": target_p,
			}
			_splashes.append({
				"pos": target_p,
				"color": FlavorPalette.get_flavor_color(int(p["flavor"])),
				"elapsed": 0.0,
				"duration": SPLASH_DURATION,
			})
			impacts.append(payload)
			bowl_impacted.emit(payload)
		else:
			next_proj.append(p)
	_projectiles = next_proj

	queue_redraw()
	return impacts


func get_active_projectile_count() -> int:
	return _projectiles.size()


func get_active_splash_count() -> int:
	return _splashes.size()


func clear_all() -> void:
	_projectiles.clear()
	_splashes.clear()
	queue_redraw()


static func _eval_parabola(start_p: Vector2, target_p: Vector2, arc_h: float, t: float) -> Vector2:
	var linear: Vector2 = start_p.lerp(target_p, t)
	var lift: float = -4.0 * arc_h * t * (1.0 - t)
	return linear + Vector2(0.0, lift)


func _draw() -> void:
	var bowl_tex: Texture2D = SpriteRegistry.get_ramen_bowl_texture()
	for p: Dictionary in _projectiles:
		if float(p["delay"]) > 0.0:
			continue
		var pos: Vector2 = p["pos"] as Vector2
		if bowl_tex != null:
			draw_circle(pos + Vector2(-12.0, 6.0), 12.0, Color(trail_color.r, trail_color.g, trail_color.b, 0.48))
			draw_set_transform(pos, float(p["angle"]) * 0.35)
			draw_texture_rect(bowl_tex, Rect2(Vector2(-26.0, -26.0), Vector2(52.0, 52.0)), false)
			draw_set_transform(Vector2.ZERO, 0.0)
			continue
		var flv_col: Color = FlavorPalette.get_flavor_color(int(p["flavor"]))
		# Steam glow & ramen bowl silhouette
		draw_circle(pos + Vector2(-10.0, 6.0), 11.0, Color(trail_color.r, trail_color.g, trail_color.b, 0.42))
		draw_circle(pos, 18.0, Color(0.92, 0.22, 0.22, 1.0))
		draw_circle(pos + Vector2(0.0, -4.0), 14.0, flv_col)
		draw_arc(pos, 18.0, 0.0, PI, 16, trail_color, 3.0, true)
		draw_circle(pos + Vector2(-4.0, -6.0), 4.0, Color(0.98, 0.94, 0.84, 1.0))

	for s: Dictionary in _splashes:
		var t: float = clampf(float(s["elapsed"]) / float(s["duration"]), 0.0, 1.0)
		var pos: Vector2 = s["pos"] as Vector2
		var col: Color = s["color"] as Color
		col.a = clampf(1.0 - t, 0.0, 1.0)
		var ring_col: Color = Color(trail_color.r, trail_color.g, trail_color.b, col.a)
		draw_arc(pos, 14.0 + t * 44.0, 0.0, TAU, 20, ring_col, 4.0 * (1.0 - t * 0.6), true)
		draw_circle(pos + Vector2(18.0 * t, -22.0 * t), 6.0 * (1.0 - t), ring_col)
		draw_circle(pos + Vector2(-20.0 * t, -14.0 * t), 5.0 * (1.0 - t), col)
