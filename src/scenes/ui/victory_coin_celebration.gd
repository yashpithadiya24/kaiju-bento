class_name VictoryCoinCelebration
extends Control

const COUNT_DURATION: float = 0.85
const COIN_COUNT: int = 10

var _target_earned: int = 0
var _start_total: int = 0
var _target_total: int = 0
var _displayed_earned: int = 0
var _displayed_total: int = 0
var _elapsed: float = 0.0
var _active: bool = false
var _vault_pulse: float = 0.0
var _coins: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(540.0, 118.0)


func _process(delta: float) -> void:
	if not _active:
		return
	step_celebration(delta)


func start_celebration(earned: int, total_after: int) -> void:
	_target_earned = maxi(0, earned)
	_target_total = maxi(0, total_after)
	_start_total = maxi(0, _target_total - _target_earned)
	_displayed_earned = 0
	_displayed_total = _start_total
	_elapsed = 0.0
	_vault_pulse = 0.0
	_active = true
	_coins.clear()
	for i: int in range(COIN_COUNT):
		_coins.append({
			"delay": float(i) * 0.055,
			"duration": 0.42,
			"elapsed": 0.0,
			"arc": -34.0 - float(i % 3) * 16.0,
			"spin": float(i) * 0.9,
			"done": false,
		})
	queue_redraw()


func step_celebration(delta: float) -> void:
	if not _active or delta <= 0.0:
		return
	_elapsed += delta
	_vault_pulse = maxf(0.0, _vault_pulse - delta * 4.5)

	var p: float = clampf(_elapsed / COUNT_DURATION, 0.0, 1.0)
	var ease_p: float = 1.0 - pow(1.0 - p, 3.0)
	_displayed_earned = int(round(lerpf(0.0, float(_target_earned), ease_p)))
	_displayed_total = _start_total + _displayed_earned

	var any_coin_flying: bool = false
	for coin: Dictionary in _coins:
		if bool(coin["done"]):
			continue
		var dt_left: float = delta
		var d: float = float(coin["delay"])
		if d > 0.0:
			if dt_left <= d:
				coin["delay"] = d - dt_left
				any_coin_flying = true
				continue
			dt_left -= d
			coin["delay"] = 0.0
		var ct: float = float(coin["elapsed"]) + dt_left
		coin["elapsed"] = ct
		coin["spin"] = float(coin["spin"]) + dt_left * 14.0
		if ct >= float(coin["duration"]):
			coin["done"] = true
			_vault_pulse = 1.0
		else:
			any_coin_flying = true

	if p >= 1.0 and not any_coin_flying:
		_displayed_earned = _target_earned
		_displayed_total = _target_total
		_active = false
	queue_redraw()


func get_displayed_earned() -> int:
	return _displayed_earned


func get_displayed_total() -> int:
	return _displayed_total


func is_animating() -> bool:
	return _active


func _draw() -> void:
	var w: float = maxf(320.0, size.x)
	var h: float = maxf(100.0, size.y)
	var left_c: Vector2 = Vector2(w * 0.24, h * 0.56)
	var right_c: Vector2 = Vector2(w * 0.76, h * 0.56)

	draw_style_box(
		FlavorPalette.make_rounded_box(Color(0.16, 0.14, 0.24, 0.92), Color(1.0, 0.86, 0.25, 0.9), 14, 2),
		Rect2(Vector2(10.0, 14.0), Vector2(w * 0.44, h - 28.0))
	)
	var pulse_pad: float = _vault_pulse * 5.0
	draw_style_box(
		FlavorPalette.make_rounded_box(Color(0.10, 0.20, 0.22, 0.94), Color(0.28, 0.92, 0.62, 1.0), 14, 3),
		Rect2(Vector2(w * 0.54 - pulse_pad, 14.0 - pulse_pad), Vector2(w * 0.44 + pulse_pad * 2.0, h - 28.0 + pulse_pad * 2.0))
	)

	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(28.0, 44.0), "STAGE REWARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.85, 0.55, 1.0))
		draw_string(font, Vector2(28.0, 82.0), "+%d COINS" % _displayed_earned, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.90, 0.28, 1.0))
		draw_string(font, Vector2(w * 0.54 + 18.0, 44.0), "TOTAL VAULT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.65, 0.96, 0.84, 1.0))
		draw_string(font, Vector2(w * 0.54 + 18.0, 82.0), "%d COINS" % _displayed_total, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.32, 0.98, 0.68, 1.0))

	for coin: Dictionary in _coins:
		if bool(coin["done"]) or float(coin["delay"]) > 0.0:
			continue
		var t: float = clampf(float(coin["elapsed"]) / float(coin["duration"]), 0.0, 1.0)
		var pos: Vector2 = left_c.lerp(right_c, t) + Vector2(0.0, float(coin["arc"]) * 4.0 * t * (1.0 - t))
		var rx: float = maxf(3.0, absf(cos(float(coin["spin"]))) * 15.0)
		var ry: float = 15.0
		draw_rect(Rect2(pos.x - rx + 2.5, pos.y - ry * 0.85, rx * 2.0, ry * 1.7), Color(0.76, 0.48, 0.08, 1.0))
		draw_rect(Rect2(pos.x - rx, pos.y - ry * 0.85, rx * 2.0, ry * 1.7), Color(1.0, 0.86, 0.22, 1.0))
		draw_rect(Rect2(pos.x - rx * 0.45, pos.y - ry * 0.55, rx * 0.9, ry * 1.1), Color(1.0, 0.97, 0.72, 0.85))
