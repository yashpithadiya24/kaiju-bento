class_name KaijuActor
extends Control

enum KaijuExpression {
	HANGRY = 0,
	CHEWING = 1,
	STARRY_EYED = 2,
}

const DEFAULT_CHEW_DURATION: float = 0.9
const STOMP_SPEED: float = 7.5
const STOMP_AMPLITUDE: float = 7.0

var boss_id: String = "noodle_rex"
var boss_name: String = "Noodle Rex"

var _expression: int = KaijuExpression.HANGRY
var _chew_timer: float = 0.0
var _stomp_phase: float = 0.0
var _chew_phase: float = 0.0
var _sparkle_phase: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220.0, 220.0)


func _process(delta: float) -> void:
	step_animation(delta)


func set_boss(new_boss_id: String, new_boss_name: String) -> void:
	boss_id = new_boss_id
	boss_name = new_boss_name
	queue_redraw()


func set_expression(expr: int) -> void:
	_expression = expr
	if expr != KaijuExpression.CHEWING:
		_chew_timer = 0.0
	queue_redraw()


func get_expression() -> int:
	return _expression


func trigger_chew(duration: float = DEFAULT_CHEW_DURATION) -> void:
	if _expression == KaijuExpression.STARRY_EYED:
		return
	_expression = KaijuExpression.CHEWING
	_chew_timer = maxf(0.1, duration)
	queue_redraw()


func trigger_starry_eyed() -> void:
	_expression = KaijuExpression.STARRY_EYED
	_chew_timer = 0.0
	queue_redraw()


func step_animation(delta: float) -> void:
	if delta <= 0.0:
		return
	_stomp_phase = fmod(_stomp_phase + STOMP_SPEED * delta, TAU)
	_sparkle_phase = fmod(_sparkle_phase + 5.5 * delta, TAU)
	if _expression == KaijuExpression.CHEWING:
		_chew_phase = fmod(_chew_phase + 18.0 * delta, TAU)
		_chew_timer = maxf(0.0, _chew_timer - delta)
		if _chew_timer <= 0.0:
			_expression = KaijuExpression.HANGRY
	queue_redraw()


func get_mouth_target_local() -> Vector2:
	var hop: float = -absf(sin(_stomp_phase)) * STOMP_AMPLITUDE
	return Vector2(size.x * 0.24, size.y * 0.42 + hop)


func get_mouth_target_global() -> Vector2:
	return global_position + get_mouth_target_local()


func _get_body_colors() -> Dictionary:
	match boss_id:
		"frost_octozilla":
			return {"body": Color(0.21, 0.52, 0.83, 1.0), "spike": Color(0.72, 0.94, 1.0, 1.0), "belly": Color(0.76, 0.88, 0.98, 1.0)}
		"magma_dragon":
			return {"body": Color(0.76, 0.20, 0.17, 1.0), "spike": Color(1.0, 0.64, 0.16, 1.0), "belly": Color(0.98, 0.80, 0.42, 1.0)}
		_:
			return {"body": Color(0.16, 0.62, 0.42, 1.0), "spike": Color(0.98, 0.78, 0.24, 1.0), "belly": Color(0.86, 0.94, 0.68, 1.0)}


func _draw() -> void:
	var w: float = maxf(160.0, size.x)
	var h: float = maxf(160.0, size.y)
	var hop: float = -absf(sin(_stomp_phase)) * STOMP_AMPLITUDE
	var cols: Dictionary = _get_body_colors()
	var body_col: Color = cols["body"] as Color
	var spike_col: Color = cols["spike"] as Color
	var belly_col: Color = cols["belly"] as Color

	# Ground shadow
	draw_rect(Rect2(w * 0.18, h * 0.88, w * 0.66, 12.0), Color(0.04, 0.05, 0.08, 0.52))

	var tex: Texture2D = SpriteRegistry.get_kaiju_texture(boss_id, _expression)
	if tex != null:
		var sx: float = 1.0 - 0.04 * sin(_chew_phase) if _expression == KaijuExpression.CHEWING else 1.0
		var sy: float = 1.0 + 0.06 * sin(_chew_phase) if _expression == KaijuExpression.CHEWING else 1.0
		var side: float = minf(w, h)
		var draw_w: float = side * sx
		var draw_h: float = side * sy
		draw_texture_rect(tex, Rect2((w - draw_w) * 0.5, (h - draw_h) + hop, draw_w, draw_h), false)
		if _expression == KaijuExpression.STARRY_EYED:
			var pulse_s: float = 1.0 + 0.18 * sin(_sparkle_phase)
			_draw_star(Vector2(w * 0.14, h * 0.10 + hop), 10.0 * pulse_s, Color(1.0, 0.92, 0.30, 0.95))
			_draw_star(Vector2(w * 0.84, h * 0.14 + hop), 11.0 * pulse_s, Color(1.0, 0.96, 0.55, 0.95))
		return

	# Dorsal spikes along back (right side)
	for i: int in range(3):
		var sy: float = h * (0.28 + float(i) * 0.16) + hop
		var tri: PackedVector2Array = PackedVector2Array([
			Vector2(w * 0.78, sy - 14.0),
			Vector2(w * 0.96, sy),
			Vector2(w * 0.78, sy + 14.0),
		])
		draw_colored_polygon(tri, spike_col)

	# Heavy torso + stomping feet
	var torso: Rect2 = Rect2(w * 0.26, h * 0.34 + hop, w * 0.56, h * 0.48)
	draw_style_box(FlavorPalette.make_rounded_box(body_col, body_col.lightened(0.24), 22, 3), torso)
	draw_style_box(
		FlavorPalette.make_rounded_box(belly_col, belly_col, 14, 0),
		Rect2(w * 0.30, h * 0.46 + hop, w * 0.26, h * 0.30)
	)
	var foot_l_y: float = h * 0.78 + maxf(0.0, sin(_stomp_phase)) * 8.0
	var foot_r_y: float = h * 0.78 + maxf(0.0, -sin(_stomp_phase)) * 8.0
	draw_style_box(FlavorPalette.make_rounded_box(body_col.darkened(0.18), body_col, 8, 2), Rect2(w * 0.28, foot_l_y, w * 0.20, h * 0.14))
	draw_style_box(FlavorPalette.make_rounded_box(body_col.darkened(0.18), body_col, 8, 2), Rect2(w * 0.56, foot_r_y, w * 0.20, h * 0.14))

	# Kaiju head facing left toward truck
	var head: Rect2 = Rect2(w * 0.12, h * 0.14 + hop, w * 0.58, h * 0.34)
	draw_style_box(FlavorPalette.make_rounded_box(body_col, body_col.lightened(0.28), 18, 3), head)

	# Boss-specific silhouette details
	match boss_id:
		"frost_octozilla":
			var crown: PackedVector2Array = PackedVector2Array([
				Vector2(w * 0.20, h * 0.14 + hop),
				Vector2(w * 0.28, h * 0.03 + hop),
				Vector2(w * 0.38, h * 0.11 + hop),
				Vector2(w * 0.46, h * 0.02 + hop),
				Vector2(w * 0.56, h * 0.14 + hop),
			])
			draw_colored_polygon(crown, Color(0.72, 0.94, 1.0, 1.0))
			for ti: int in range(3):
				var tx: float = w * (0.28 + float(ti) * 0.20)
				var tentacle: PackedVector2Array = PackedVector2Array([
					Vector2(tx, h * 0.80 + hop),
					Vector2(tx - 10.0, h * 0.87 + hop),
					Vector2(tx + 8.0, h * 0.93),
				])
				draw_polyline(tentacle, Color(0.42, 0.88, 1.0, 0.95), 6.0, true)
		"magma_dragon":
			var wing: PackedVector2Array = PackedVector2Array([
				Vector2(w * 0.72, h * 0.38 + hop),
				Vector2(w * 0.98, h * 0.14 + hop),
				Vector2(w * 0.92, h * 0.44 + hop),
				Vector2(w * 0.82, h * 0.58 + hop),
			])
			draw_colored_polygon(wing, Color(0.95, 0.34, 0.14, 0.92))
			for hx: float in [w * 0.26, w * 0.52]:
				var horn: PackedVector2Array = PackedVector2Array([
					Vector2(hx - 7.0, h * 0.14 + hop),
					Vector2(hx + 4.0, h * 0.03 + hop),
					Vector2(hx + 8.0, h * 0.14 + hop),
				])
				draw_colored_polygon(horn, Color(1.0, 0.74, 0.20, 1.0))
		_:
			draw_rect(Rect2(head.position.x + 6.0, head.position.y + 10.0, head.size.x - 12.0, 9.0), Color(1.0, 0.86, 0.28, 1.0))

	var eye_c: Vector2 = Vector2(w * 0.34, h * 0.27 + hop)
	var mouth_c: Vector2 = Vector2(w * 0.24, h * 0.40 + hop)

	match _expression:
		KaijuExpression.HANGRY:
			draw_circle(eye_c, 13.0, Color(1.0, 0.96, 0.85, 1.0))
			draw_circle(eye_c + Vector2(-4.0, 0.0), 6.0, Color(0.88, 0.14, 0.18, 1.0))
			draw_line(eye_c + Vector2(-16.0, -16.0), eye_c + Vector2(14.0, -6.0), Color(0.08, 0.08, 0.12, 1.0), 5.0)
			draw_rect(Rect2(mouth_c.x - 14.0, mouth_c.y - 8.0, 42.0, 18.0), Color(0.45, 0.08, 0.12, 1.0))
			draw_line(Vector2(mouth_c.x - 8.0, mouth_c.y - 8.0), Vector2(mouth_c.x - 2.0, mouth_c.y), Color.WHITE, 3.0)
			draw_line(Vector2(mouth_c.x + 8.0, mouth_c.y - 8.0), Vector2(mouth_c.x + 14.0, mouth_c.y), Color.WHITE, 3.0)
		KaijuExpression.CHEWING:
			draw_arc(eye_c, 11.0, PI, TAU, 12, Color(0.08, 0.10, 0.14, 1.0), 4.0, true)
			draw_circle(eye_c + Vector2(18.0, 14.0), 10.0, Color(1.0, 0.52, 0.62, 0.72))
			var jaw: float = 5.0 + absf(sin(_chew_phase)) * 7.0
			draw_rect(Rect2(mouth_c.x - 10.0, mouth_c.y - jaw * 0.5, 34.0, jaw), Color(0.65, 0.18, 0.24, 1.0))
		KaijuExpression.STARRY_EYED:
			var pulse: float = 1.0 + 0.18 * sin(_sparkle_phase)
			_draw_star(eye_c, 16.0 * pulse, Color(1.0, 0.92, 0.26, 1.0))
			_draw_star(Vector2(w * 0.14, h * 0.10 + hop), 9.0 * pulse, Color(1.0, 0.82, 0.92, 0.95))
			_draw_star(Vector2(w * 0.72, h * 0.12 + hop), 10.0 * pulse, Color(1.0, 0.95, 0.45, 0.95))
			draw_circle(eye_c + Vector2(18.0, 14.0), 10.0, Color(1.0, 0.48, 0.64, 0.8))
			draw_arc(mouth_c + Vector2(8.0, -4.0), 14.0, 0.15, PI - 0.15, 14, Color(0.12, 0.08, 0.12, 1.0), 4.0, true)


func _draw_star(center: Vector2, r: float, color: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.32, -r * 0.32),
		center + Vector2(r, 0.0),
		center + Vector2(r * 0.32, r * 0.32),
		center + Vector2(0.0, r),
		center + Vector2(-r * 0.32, r * 0.32),
		center + Vector2(-r, 0.0),
		center + Vector2(-r * 0.32, -r * 0.32),
	])
	draw_colored_polygon(pts, color)
