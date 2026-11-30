class_name FlavorPalette
extends RefCounted

const FLAVOR_COLORS: Dictionary = {
	PieceCatalog.Flavor.BROTH: Color(0.90, 0.62, 0.14, 1.0),
	PieceCatalog.Flavor.TEMPURA: Color(0.96, 0.78, 0.26, 1.0),
	PieceCatalog.Flavor.CHIVE: Color(0.23, 0.70, 0.45, 1.0),
	PieceCatalog.Flavor.CHILI: Color(0.90, 0.22, 0.27, 1.0),
	PieceCatalog.Flavor.NARUTO: Color(0.95, 0.47, 0.65, 1.0),
	PieceCatalog.Flavor.EGG: Color(0.96, 0.91, 0.81, 1.0),
}

const FLAVOR_EMBLEMS: Dictionary = {
	PieceCatalog.Flavor.BROTH: "wave",
	PieceCatalog.Flavor.TEMPURA: "bolt",
	PieceCatalog.Flavor.CHIVE: "star",
	PieceCatalog.Flavor.CHILI: "flame",
	PieceCatalog.Flavor.NARUTO: "spiral",
	PieceCatalog.Flavor.EGG: "oval",
}


static func get_flavor_color(flavor_id: int) -> Color:
	return FLAVOR_COLORS.get(flavor_id, Color(0.35, 0.40, 0.50, 1.0)) as Color


static func get_emblem_name(flavor_id: int) -> String:
	return str(FLAVOR_EMBLEMS.get(flavor_id, "none"))


static func make_rounded_box(
	fill_color: Color,
	border_color: Color,
	corner_radius: int = 10,
	border_width: int = 2
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill_color
	box.border_color = border_color
	box.set_corner_radius_all(corner_radius)
	box.set_border_width_all(border_width)
	return box


static func draw_tile(
	canvas: CanvasItem,
	rect: Rect2,
	flavor_id: int,
	is_frozen: bool = false,
	is_bonus: bool = false,
	alpha: float = 1.0
) -> void:
	var radius: int = maxi(4, int(round(minf(rect.size.x, rect.size.y) * 0.16)))
	var tex: Texture2D = SpriteRegistry.get_tile_texture(flavor_id)
	if tex != null:
		var tint: Color = Color(0.55, 0.84, 1.0, 0.85 * alpha) if is_frozen else Color(1.0, 1.0, 1.0, alpha)
		canvas.draw_texture_rect(tex, rect, false, tint)
		if is_frozen:
			canvas.draw_style_box(make_rounded_box(Color(0.48, 0.78, 0.95, 0.22 * alpha), Color(0.82, 0.95, 1.0, 0.9 * alpha), radius, 3), rect)
			_draw_frost_cross(canvas, rect, Color(0.92, 0.98, 1.0, 0.9 * alpha))
		if is_bonus:
			canvas.draw_style_box(make_rounded_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 0.88, 0.25, alpha), radius, 3), rect)
			_draw_bonus_badge(canvas, rect, alpha)
		return

	var base: Color = get_flavor_color(flavor_id)
	base.a *= alpha
	var border: Color = base.lightened(0.28)
	if is_bonus:
		border = Color(1.0, 0.88, 0.25, alpha)
	elif is_frozen:
		base = Color(0.48, 0.78, 0.95, alpha)
		border = Color(0.82, 0.95, 1.0, alpha)

	var bw: int = 3 if (is_bonus or is_frozen) else 2
	canvas.draw_style_box(make_rounded_box(base, border, radius, bw), rect)

	var emblem_color: Color = Color(1.0, 1.0, 1.0, 0.88 * alpha)
	if flavor_id == PieceCatalog.Flavor.EGG:
		emblem_color = Color(0.95, 0.62, 0.22, 0.95 * alpha)

	if is_frozen:
		_draw_frost_cross(canvas, rect, Color(0.92, 0.98, 1.0, 0.9 * alpha))
	else:
		_draw_emblem(canvas, rect, get_emblem_name(flavor_id), emblem_color)

	if is_bonus:
		_draw_bonus_badge(canvas, rect, alpha)


static func _draw_bonus_badge(canvas: CanvasItem, rect: Rect2, alpha: float) -> void:
	var badge_r: float = minf(rect.size.x, rect.size.y) * 0.14
	var badge_pos: Vector2 = Vector2(rect.position.x + rect.size.x - badge_r * 1.4, rect.position.y + badge_r * 1.4)
	canvas.draw_circle(badge_pos, badge_r, Color(1.0, 0.92, 0.25, alpha))


static func _draw_emblem(canvas: CanvasItem, rect: Rect2, emblem: String, color: Color) -> void:
	var c: Vector2 = rect.get_center()
	var r: float = minf(rect.size.x, rect.size.y) * 0.28
	var lw: float = maxf(2.0, r * 0.18)

	match emblem:
		"wave":
			var pts1: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r, -r * 0.25),
				c + Vector2(-r * 0.35, -r * 0.65),
				c + Vector2(r * 0.35, r * 0.05),
				c + Vector2(r, -r * 0.35),
			])
			var pts2: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r, r * 0.45),
				c + Vector2(-r * 0.35, r * 0.05),
				c + Vector2(r * 0.35, r * 0.75),
				c + Vector2(r, r * 0.35),
			])
			canvas.draw_polyline(pts1, color, lw, true)
			canvas.draw_polyline(pts2, color, lw, true)
		"bolt":
			var bolt: PackedVector2Array = PackedVector2Array([
				c + Vector2(r * 0.15, -r),
				c + Vector2(-r * 0.55, r * 0.05),
				c + Vector2(0.0, r * 0.05),
				c + Vector2(-r * 0.2, r),
				c + Vector2(r * 0.55, -r * 0.08),
				c + Vector2(0.0, -r * 0.08),
			])
			canvas.draw_colored_polygon(bolt, color)
		"star":
			var star: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r),
				c + Vector2(r * 0.3, -r * 0.3),
				c + Vector2(r, 0.0),
				c + Vector2(r * 0.3, r * 0.3),
				c + Vector2(0.0, r),
				c + Vector2(-r * 0.3, r * 0.3),
				c + Vector2(-r, 0.0),
				c + Vector2(-r * 0.3, -r * 0.3),
			])
			canvas.draw_colored_polygon(star, color)
		"flame":
			var flame: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r),
				c + Vector2(r * 0.68, r * 0.15),
				c + Vector2(r * 0.35, r * 0.9),
				c + Vector2(0.0, r * 0.55),
				c + Vector2(-r * 0.35, r * 0.9),
				c + Vector2(-r * 0.68, r * 0.15),
			])
			canvas.draw_colored_polygon(flame, color)
		"spiral":
			canvas.draw_arc(c, r * 0.85, 0.0, TAU, 20, color, lw, true)
			canvas.draw_arc(c, r * 0.42, 0.3, TAU * 0.85, 16, color, lw, true)
		"oval":
			canvas.draw_circle(c, r * 0.78, color)
			canvas.draw_circle(c + Vector2(-r * 0.22, -r * 0.22), r * 0.2, Color(1.0, 1.0, 1.0, 0.65))


static func _draw_frost_cross(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var c: Vector2 = rect.get_center()
	var r: float = minf(rect.size.x, rect.size.y) * 0.3
	var lw: float = maxf(2.0, r * 0.16)
	canvas.draw_line(c + Vector2(-r, 0.0), c + Vector2(r, 0.0), color, lw)
	canvas.draw_line(c + Vector2(0.0, -r), c + Vector2(0.0, r), color, lw)
	canvas.draw_line(c + Vector2(-r * 0.65, -r * 0.65), c + Vector2(r * 0.65, r * 0.65), color, lw)
	canvas.draw_line(c + Vector2(r * 0.65, -r * 0.65), c + Vector2(-r * 0.65, r * 0.65), color, lw)
