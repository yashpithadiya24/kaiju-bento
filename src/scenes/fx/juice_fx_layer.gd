class_name JuiceFxLayer
extends Control

const DANGER_THRESHOLD: float = 0.25
const DEFAULT_HIT_STOP: float = 0.055
const POPUP_DURATION: float = 0.85

var _recoil_target: Control = null
var _recoil_base_pos: Vector2 = Vector2.ZERO
var _has_recoil_base: bool = false
var _recoil_timer: float = 0.0
var _recoil_duration: float = 0.22
var _recoil_strength: float = 0.0
var _recoil_offset: Vector2 = Vector2.ZERO

var _hit_stop_timer: float = 0.0
var _danger_intensity: float = 0.0
var _danger_pulse_phase: float = 0.0

var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 25
	_rng.randomize()

func _process(delta: float) -> void:
	step_juice(delta)

func set_recoil_target(target: Control) -> void:
	_recoil_target = target
	_has_recoil_base = target != null
	if target != null:
		_recoil_base_pos = target.position

func trigger_hit_stop(duration: float = DEFAULT_HIT_STOP) -> void:
	_hit_stop_timer = maxf(_hit_stop_timer, maxf(0.0, duration))

func is_hit_stop_active() -> bool:
	return _hit_stop_timer > 0.0

func trigger_camera_recoil(strength: float = 10.0, duration: float = 0.22) -> void:
	_recoil_strength = maxf(_recoil_strength, strength)
	_recoil_duration = maxf(0.05, duration)
	_recoil_timer = _recoil_duration
	if _recoil_target != null and not _has_recoil_base:
		_recoil_base_pos = _recoil_target.position
		_has_recoil_base = true
	_recoil_offset = Vector2(-_recoil_strength, _recoil_strength * 0.45)
	if _recoil_target != null:
		_recoil_target.position = _recoil_base_pos + _recoil_offset

func is_recoiling() -> bool:
	return _recoil_timer > 0.0

func get_recoil_offset() -> Vector2:
	return _recoil_offset

func set_danger_intensity(distance_ratio: float) -> void:
	if distance_ratio < DANGER_THRESHOLD:
		_danger_intensity = clampf((DANGER_THRESHOLD - distance_ratio) / DANGER_THRESHOLD, 0.0, 1.0)
	else:
		_danger_intensity = 0.0
	queue_redraw()

func is_danger_vignette_active() -> bool:
	return _danger_intensity > 0.01

func get_danger_intensity() -> float:
	return _danger_intensity

func spawn_steam_broth_burst(global_pos: Vector2, flavor_id: int, count: int = 12) -> void:
	var local_origin: Vector2 = global_pos - global_position
	var broth_col: Color = FlavorPalette.get_flavor_color(flavor_id)
	for i: int in range(maxi(1, count)):
		var is_steam: bool = (i % 2 == 0)
		var angle: float = _rng.randf_range(-PI, 0.0) if is_steam else _rng.randf_range(0.0, TAU)
		var speed: float = _rng.randf_range(70.0, 190.0) if is_steam else _rng.randf_range(120.0, 260.0)
		_particles.append({
			"pos": local_origin,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"gravity": -60.0 if is_steam else 420.0,
			"radius": _rng.randf_range(10.0, 18.0) if is_steam else _rng.randf_range(5.0, 10.0),
			"color": Color(1.0, 0.97, 0.92, 0.72) if is_steam else broth_col,
			"elapsed": 0.0,
			"duration": _rng.randf_range(0.38, 0.65),
		})
	queue_redraw()

func spawn_comic_popup(text: String, global_pos: Vector2, accent_color: Color = Color(1.0, 0.88, 0.24, 1.0)) -> void:
	if text.is_empty():
		return
	_popups.append({
		"text": text,
		"pos": global_pos - global_position,
		"color": accent_color,
		"elapsed": 0.0,
		"duration": POPUP_DURATION,
	})
	queue_redraw()

static func pick_comic_callout(result: Dictionary) -> String:
	var lines: int = int(result.get("lines_cleared", 0))
	var streak: int = int(result.get("new_streak", 0))
	var pure: int = int(result.get("same_flavor_lines", 0))
	if lines >= 3:
		return "SUPREME BENTO!"
	if lines == 2:
		return "DOUBLE DELICIOUS!"
	if streak >= 2:
		return "COMBO x%d!" % streak
	if pure >= 1:
		return "PURE FLAVOR!"
	if lines >= 1:
		return "DELICIOUS!"
	return ""

func get_active_particle_count() -> int:
	return _particles.size()

func get_active_popup_count() -> int:
	return _popups.size()

func clear_all() -> void:
	_hit_stop_timer = 0.0
	_recoil_timer = 0.0
	_recoil_strength = 0.0
	_recoil_offset = Vector2.ZERO
	_danger_intensity = 0.0
	_particles.clear()
	_popups.clear()
	if _recoil_target != null and _has_recoil_base:
		_recoil_target.position = _recoil_base_pos
	queue_redraw()

func step_juice(delta: float) -> void:
	if delta <= 0.0:
		return
	var dirty: bool = false

	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - delta)
		dirty = true

	if _recoil_timer > 0.0:
		_recoil_timer = maxf(0.0, _recoil_timer - delta)
		if _recoil_timer <= 0.0:
			_recoil_offset = Vector2.ZERO
			_recoil_strength = 0.0
		else:
			var decay: float = _recoil_timer / _recoil_duration
			_recoil_offset = Vector2(
				-cos(_recoil_timer * 42.0) * _recoil_strength * decay,
				sin(_recoil_timer * 34.0) * _recoil_strength * 0.45 * decay
			)
		if _recoil_target != null and _has_recoil_base:
			_recoil_target.position = _recoil_base_pos + _recoil_offset
		dirty = true

	if _danger_intensity > 0.0:
		_danger_pulse_phase = fmod(_danger_pulse_phase + 7.0 * delta, TAU)
		dirty = true

	if not _particles.is_empty():
		var next_p: Array[Dictionary] = []
		for p: Dictionary in _particles:
			var t: float = float(p["elapsed"]) + delta
			if t < float(p["duration"]):
				var vel: Vector2 = p["vel"] as Vector2
				vel.y += float(p["gravity"]) * delta
				p["vel"] = vel
				p["pos"] = (p["pos"] as Vector2) + vel * delta
				p["elapsed"] = t
				next_p.append(p)
		_particles = next_p
		dirty = true

	if not _popups.is_empty():
		var next_pop: Array[Dictionary] = []
		for pop: Dictionary in _popups:
			var t: float = float(pop["elapsed"]) + delta
			if t < float(pop["duration"]):
				pop["elapsed"] = t
				next_pop.append(pop)
		_popups = next_pop
		dirty = true

	if dirty:
		queue_redraw()


func _draw() -> void:
	var w: float = maxf(1.0, size.x)
	var h: float = maxf(1.0, size.y)

	# Danger screen-edge pulsing crimson vignette
	if _danger_intensity > 0.01:
		var pulse: float = 0.55 + 0.45 * sin(_danger_pulse_phase)
		var alpha: float = clampf(_danger_intensity * pulse * 0.42, 0.0, 0.48)
		var edge_col: Color = Color(0.95, 0.12, 0.16, alpha)
		var band: float = 28.0 + 16.0 * _danger_intensity
		draw_rect(Rect2(0.0, 0.0, w, band), edge_col)
		draw_rect(Rect2(0.0, h - band, w, band), edge_col)
		draw_rect(Rect2(0.0, band, band, h - band * 2.0), edge_col)
		draw_rect(Rect2(w - band, band, band, h - band * 2.0), edge_col)

	# Steam & broth particles
	for p: Dictionary in _particles:
		var t: float = clampf(float(p["elapsed"]) / float(p["duration"]), 0.0, 1.0)
		var col: Color = p["color"] as Color
		col.a *= clampf(1.0 - t, 0.0, 1.0)
		var r: float = maxf(1.5, float(p["radius"]) * (1.0 - t * 0.45))
		draw_circle(p["pos"] as Vector2, r, col)

	# Anime comic callout popups
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	for pop: Dictionary in _popups:
		var t: float = clampf(float(pop["elapsed"]) / float(pop["duration"]), 0.0, 1.0)
		var pop_scale: float = lerpf(0.55, 1.16, clampf(t / 0.18, 0.0, 1.0)) if t < 0.18 else lerpf(1.16, 1.0, clampf((t - 0.18) / 0.18, 0.0, 1.0))
		var alpha: float = clampf(1.0 - maxf(0.0, (t - 0.62) / 0.38), 0.0, 1.0)
		var text: String = str(pop["text"])
		var fsize: int = int(round(40.0 * pop_scale))
		var tsize: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var center: Vector2 = (pop["pos"] as Vector2) + Vector2(0.0, -56.0 * t)
		var pill: Rect2 = Rect2(center - Vector2(tsize.x * 0.5 + 24.0, tsize.y * 0.65 + 10.0), Vector2(tsize.x + 48.0, tsize.y + 22.0))
		var accent: Color = pop["color"] as Color
		accent.a *= alpha
		draw_style_box(FlavorPalette.make_rounded_box(Color(0.08, 0.09, 0.16, 0.88 * alpha), accent, 16, 4), pill)
		var draw_pos: Vector2 = Vector2(center.x - tsize.x * 0.5, center.y + tsize.y * 0.32)
		draw_string(font, draw_pos + Vector2(2.0, 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.0, 0.0, 0.0, 0.85 * alpha))
		draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, accent)
