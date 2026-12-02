class_name StoreIconBadge
extends Control

var icon_kind: String = "cannon_power"
var accent_color: Color = Color(0.98, 0.72, 0.24, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(54.0, 54.0)


func setup(kind: String, col: Color = Color(0.98, 0.72, 0.24, 1.0), badge_size: float = 54.0) -> void:
	icon_kind = kind
	accent_color = col
	custom_minimum_size = Vector2(badge_size, badge_size)
	queue_redraw()


func _draw() -> void:
	var raw_min: float = minf(size.x, size.y)
	var s: float = raw_min if raw_min > 8.0 else maxf(24.0, custom_minimum_size.x)
	var rect: Rect2 = Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s))
	var box: StyleBoxFlat = FlavorPalette.make_rounded_box(Color(0.14, 0.18, 0.28, 1.0), accent_color, int(round(s * 0.22)), 2)
	draw_style_box(box, rect)
	var c: Vector2 = rect.get_center()
	var sc: float = s / 54.0
	draw_set_transform(c, 0.0, Vector2(sc, sc))
	match icon_kind:
		"cannon_power":
			draw_circle(Vector2(-4.0, 6.0), 11.0, Color(0.28, 0.34, 0.44, 1.0))
			draw_line(Vector2(-4.0, 4.0), Vector2(14.0, -10.0), accent_color, 8.0)
			draw_circle(Vector2(14.0, -10.0), 5.0, Color(1.0, 0.94, 0.55, 1.0))
		"broth_heat":
			var flame: PackedVector2Array = PackedVector2Array([
				Vector2(0.0, -16.0), Vector2(12.0, 4.0),
				Vector2(6.0, 14.0), Vector2(-6.0, 14.0), Vector2(-12.0, 4.0)
			])
			draw_colored_polygon(flame, Color(0.98, 0.34, 0.20, 1.0))
			draw_circle(Vector2(0.0, 5.0), 6.0, Color(1.0, 0.88, 0.30, 1.0))
		"turbo_speed":
			var bolt: PackedVector2Array = PackedVector2Array([
				Vector2(4.0, -16.0), Vector2(-8.0, 2.0), Vector2(1.0, 2.0),
				Vector2(-4.0, 16.0), Vector2(10.0, -2.0), Vector2(1.0, -2.0)
			])
			draw_colored_polygon(bolt, Color(0.28, 0.92, 1.0, 1.0))
		"reroll":
			draw_arc(Vector2.ZERO, 13.0, 0.3, PI * 1.65, 16, accent_color, 4.0, true)
			var tip: Vector2 = Vector2(12.0, -5.0)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-9.0, -3.0), tip + Vector2(-2.0, 7.0)]), accent_color)
		"mega_bowl":
			draw_arc(Vector2(0.0, 2.0), 14.0, 0.0, PI, 16, Color(1.0, 0.84, 0.24, 1.0), 5.0, true)
			draw_rect(Rect2(-14.0, -3.0, 28.0, 6.0), Color(0.96, 0.44, 0.16, 1.0))
			draw_circle(Vector2(-5.0, -9.0), 3.0, Color(1.0, 0.96, 0.85, 0.95))
			draw_circle(Vector2(5.0, -11.0), 3.0, Color(1.0, 0.96, 0.85, 0.95))
		"freeze":
			for i: int in range(3):
				var ang: float = float(i) * (PI / 3.0)
				var d: Vector2 = Vector2(cos(ang), sin(ang)) * 14.0
				draw_line(-d, d, Color(0.55, 0.94, 1.0, 1.0), 3.0)
			draw_circle(Vector2.ZERO, 4.5, Color.WHITE)
		_:
			draw_rect(Rect2(-14.0, -9.0, 28.0, 16.0), accent_color)
			draw_circle(Vector2(-8.0, 9.0), 4.5, Color(0.12, 0.14, 0.20, 1.0))
			draw_circle(Vector2(8.0, 9.0), 4.5, Color(0.12, 0.14, 0.20, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
