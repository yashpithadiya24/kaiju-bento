class_name MechTruckActor
extends Control

const BOB_SPEED: float = 11.0
const BOB_AMPLITUDE: float = 4.0
const WHEEL_SPIN_SPEED: float = 14.0
const RECOIL_DECAY_SPEED: float = 75.0
const RECOIL_KICK_PX: float = 16.0

var skin_tint: Color = Color.WHITE

var _bob_phase: float = 0.0
var _wheel_angle: float = 0.0
var _recoil_offset: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220.0, 150.0)


func _process(delta: float) -> void:
	step_animation(delta)


func step_animation(delta: float) -> void:
	if delta <= 0.0:
		return
	_bob_phase = fmod(_bob_phase + BOB_SPEED * delta, TAU)
	_wheel_angle = fmod(_wheel_angle + WHEEL_SPIN_SPEED * delta, TAU)
	if _recoil_offset > 0.0:
		_recoil_offset = maxf(0.0, _recoil_offset - RECOIL_DECAY_SPEED * delta)
	queue_redraw()


func trigger_cannon_recoil() -> void:
	_recoil_offset = RECOIL_KICK_PX
	queue_redraw()


func get_bob_offset() -> float:
	return sin(_bob_phase) * BOB_AMPLITUDE


func get_wheel_angle() -> float:
	return _wheel_angle


func get_recoil_offset() -> float:
	return _recoil_offset


func get_cannon_muzzle_local() -> Vector2:
	var bob: float = get_bob_offset()
	return Vector2(size.x * 0.74 - _recoil_offset * 0.7, size.y * 0.14 + bob)


func get_cannon_muzzle_global() -> Vector2:
	return global_position + get_cannon_muzzle_local()


func _draw() -> void:
	var w: float = maxf(140.0, size.x)
	var h: float = maxf(100.0, size.y)
	var bob: float = get_bob_offset()

	# Ground shadow
	draw_rect(Rect2(w * 0.08, h * 0.86, w * 0.84, 12.0), Color(0.04, 0.05, 0.08, 0.55))

	var tex: Texture2D = SpriteRegistry.get_mech_truck_texture()
	if tex != null:
		var dst: Rect2 = _fit_rect(tex.get_size(), Rect2(Vector2(-_recoil_offset * 0.65, bob), Vector2(w, h)))
		draw_texture_rect(tex, dst, false, skin_tint)
		if _recoil_offset > 4.0:
			var muzzle: Vector2 = get_cannon_muzzle_local()
			var flash_alpha: float = clampf((_recoil_offset - 4.0) / (RECOIL_KICK_PX - 4.0), 0.25, 1.0)
			draw_circle(muzzle, 18.0, Color(1.0, 0.55, 0.12, 0.55 * flash_alpha))
			draw_circle(muzzle, 10.0, Color(1.0, 0.92, 0.45, 0.95 * flash_alpha))
		return

	# Twin roof ramen-mortar cannons angled upward-right toward chasing Kaiju
	var turret_base: Vector2 = Vector2(w * 0.54, h * 0.34 + bob)
	var recoil_vec: Vector2 = Vector2(-_recoil_offset * 0.82, _recoil_offset * 0.48)
	var barrel_dir: Vector2 = Vector2(46.0, -24.0)
	var b1_start: Vector2 = turret_base + Vector2(-6.0, -8.0) + recoil_vec
	var b2_start: Vector2 = turret_base + Vector2(6.0, 2.0) + recoil_vec
	draw_line(b1_start, b1_start + barrel_dir, Color(0.28, 0.33, 0.44, 1.0), 12.0)
	draw_line(b2_start, b2_start + barrel_dir, Color(0.36, 0.42, 0.54, 1.0), 12.0)
	draw_circle(b1_start + barrel_dir, 6.5, Color(1.0, 0.72, 0.22, 1.0))
	draw_circle(b2_start + barrel_dir, 6.5, Color(1.0, 0.82, 0.30, 1.0))
	draw_style_box(
		FlavorPalette.make_rounded_box(Color(0.20, 0.25, 0.35, 1.0), Color(0.45, 0.88, 1.0, 1.0), 8, 2),
		Rect2(turret_base - Vector2(26.0, 18.0), Vector2(52.0, 26.0))
	)

	# Rear ramen kitchen cargo box
	var cargo_rect: Rect2 = Rect2(w * 0.34, h * 0.34 + bob, w * 0.56, h * 0.40)
	draw_style_box(
		FlavorPalette.make_rounded_box(Color(0.86, 0.22, 0.26, 1.0) * skin_tint, Color(1.0, 0.84, 0.30, 1.0), 10, 3),
		cargo_rect
	)
	# Neon horizontal stripe + ramen bowl badge on cargo side
	draw_rect(Rect2(cargo_rect.position.x + 6.0, cargo_rect.position.y + cargo_rect.size.y * 0.62, cargo_rect.size.x - 12.0, 8.0), Color(0.26, 0.90, 1.0, 0.92))
	var emblem_c: Vector2 = cargo_rect.get_center() + Vector2(0.0, -4.0)
	draw_circle(emblem_c, 15.0, Color(0.98, 0.92, 0.80, 1.0))
	draw_arc(emblem_c, 15.0, 0.0, PI, 14, Color(0.95, 0.45, 0.20, 1.0), 4.0, true)

	# Front armored cab (facing left)
	var cab_rect: Rect2 = Rect2(w * 0.08, h * 0.44 + bob, w * 0.28, h * 0.30)
	draw_style_box(
		FlavorPalette.make_rounded_box(Color(0.95, 0.66, 0.18, 1.0), Color(1.0, 0.92, 0.65, 1.0), 9, 3),
		cab_rect
	)
	# Glowing cockpit windshield + headlight beam
	draw_rect(Rect2(cab_rect.position.x + 6.0, cab_rect.position.y + 8.0, cab_rect.size.x * 0.55, cab_rect.size.y * 0.44), Color(0.32, 0.92, 1.0, 0.95))
	draw_rect(Rect2(cab_rect.position.x - 6.0, cab_rect.position.y + cab_rect.size.y * 0.64, 10.0, 10.0), Color(1.0, 0.98, 0.72, 1.0))

	# Heavy spinning wheels
	_draw_wheel(Vector2(w * 0.24, h * 0.78), 22.0)
	_draw_wheel(Vector2(w * 0.74, h * 0.78), 22.0)


func _draw_wheel(center: Vector2, radius: float) -> void:
	draw_circle(center, radius, Color(0.10, 0.12, 0.16, 1.0))
	draw_circle(center, radius * 0.58, Color(0.42, 0.48, 0.58, 1.0))
	var spoke_a: Vector2 = Vector2(cos(_wheel_angle), sin(_wheel_angle)) * (radius * 0.52)
	var spoke_b: Vector2 = Vector2(-spoke_a.y, spoke_a.x)
	draw_line(center - spoke_a, center + spoke_a, Color(0.95, 0.85, 0.35, 1.0), 3.0)
	draw_line(center - spoke_b, center + spoke_b, Color(0.95, 0.85, 0.35, 1.0), 3.0)


static func _fit_rect(tex_size: Vector2, bounds: Rect2) -> Rect2:
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return bounds
	var scale_f: float = minf(bounds.size.x / tex_size.x, bounds.size.y / tex_size.y)
	var fitted: Vector2 = tex_size * scale_f
	var offset: Vector2 = (bounds.size - fitted) * 0.5
	return Rect2(bounds.position + offset, fitted)
