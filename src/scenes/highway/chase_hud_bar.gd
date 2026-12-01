class_name ChaseHudBar
extends Control

const DANGER_DISTANCE_RATIO: float = 0.25
const HUD_STRIP_HEIGHT: float = 104.0

var _stage_id: int = 1
var _boss_name: String = "Noodle Rex"
var _fullness: float = 0.0
var _target_fullness: float = 600.0
var _distance: float = 100.0
var _max_distance: float = 120.0
var _hazard_warning_active: bool = false
var _hazard_warning_text: String = ""
var _hazard_warning_progress: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, HUD_STRIP_HEIGHT)


func update_status(
	boss_name: String,
	stage_id: int,
	fullness: float,
	target_fullness: float,
	distance: float,
	max_distance: float
) -> void:
	_boss_name = boss_name
	_stage_id = stage_id
	_fullness = maxf(0.0, fullness)
	_target_fullness = maxf(1.0, target_fullness)
	_distance = maxf(0.0, distance)
	_max_distance = maxf(1.0, max_distance)
	queue_redraw()


func get_fullness_ratio() -> float:
	return clampf(_fullness / _target_fullness, 0.0, 1.0)


func get_distance_ratio() -> float:
	return clampf(_distance / _max_distance, 0.0, 1.0)


func is_danger_zone() -> bool:
	return get_distance_ratio() < DANGER_DISTANCE_RATIO


func set_hazard_warning(text: String, progress: float, active: bool) -> void:
	_hazard_warning_text = text
	_hazard_warning_progress = clampf(progress, 0.0, 1.0)
	_hazard_warning_active = active
	queue_redraw()


func is_hazard_warning_active() -> bool:
	return _hazard_warning_active


func get_hazard_warning_text() -> String:
	return _hazard_warning_text


func _draw_shadow_text(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, font_size: int, color: Color) -> void:
	draw_string(font, pos + Vector2(2.0, 2.0), text, align, width, font_size, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(font, pos, text, align, width, font_size, color)


func _draw() -> void:
	var w: float = maxf(320.0, size.x)
	var pad: float = 18.0
	var bar_w: float = (w - pad * 3.0) * 0.5
	var bar_h: float = 34.0
	var bar_y: float = 54.0

	draw_rect(Rect2(0.0, 0.0, w, HUD_STRIP_HEIGHT), Color(0.06, 0.07, 0.12, 0.68))

	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font != null:
		var title: String = "STAGE %d  •  %s" % [_stage_id, _boss_name.to_upper()]
		_draw_shadow_text(font, Vector2(pad, 34.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.98, 0.94, 0.84, 1.0))

	var full_rect: Rect2 = Rect2(pad, bar_y, bar_w, bar_h)
	draw_style_box(FlavorPalette.make_rounded_box(Color(0.14, 0.16, 0.24, 0.95), Color(0.95, 0.72, 0.25, 0.9), 8, 2), full_rect)
	var full_fill_w: float = maxf(0.0, (bar_w - 4.0) * get_fullness_ratio())
	if full_fill_w > 2.0:
		draw_style_box(
			FlavorPalette.make_rounded_box(Color(0.96, 0.64, 0.16, 1.0), Color(1.0, 0.88, 0.40, 1.0), 6, 0),
			Rect2(full_rect.position + Vector2(2.0, 2.0), Vector2(full_fill_w, bar_h - 4.0))
		)

	var dist_rect: Rect2 = Rect2(pad * 2.0 + bar_w, bar_y, bar_w, bar_h)
	var dist_ratio: float = get_distance_ratio()
	var dist_color: Color = Color(0.22, 0.84, 0.94, 1.0)
	if dist_ratio < DANGER_DISTANCE_RATIO:
		dist_color = Color(0.96, 0.24, 0.28, 1.0)
	elif dist_ratio < 0.5:
		dist_color = Color(0.96, 0.72, 0.20, 1.0)

	draw_style_box(FlavorPalette.make_rounded_box(Color(0.14, 0.16, 0.24, 0.95), dist_color, 8, 2), dist_rect)
	var dist_fill_w: float = maxf(0.0, (bar_w - 4.0) * dist_ratio)
	if dist_fill_w > 2.0:
		draw_style_box(
			FlavorPalette.make_rounded_box(dist_color, dist_color, 6, 0),
			Rect2(dist_rect.position + Vector2(2.0, 2.0), Vector2(dist_fill_w, bar_h - 4.0))
		)

	if font != null:
		var full_txt: String = "FULLNESS %d/%d" % [int(round(_fullness)), int(round(_target_fullness))]
		var dist_txt: String = "DIST %dm" % int(round(_distance))
		_draw_shadow_text(font, Vector2(full_rect.position.x + 12.0, bar_y + 25.0), full_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
		_draw_shadow_text(font, Vector2(dist_rect.position.x + 12.0, bar_y + 25.0), dist_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

	if _hazard_warning_active and not _hazard_warning_text.is_empty():
		var pill_w: float = minf(w - 40.0, 420.0)
		var pill_rect: Rect2 = Rect2((w - pill_w) * 0.5, HUD_STRIP_HEIGHT + 6.0, pill_w, 32.0)
		var pulse: float = 0.72 + 0.28 * _hazard_warning_progress
		var fill_col: Color = Color(0.86, 0.16, 0.20, 0.94 * pulse)
		draw_style_box(FlavorPalette.make_rounded_box(fill_col, Color(1.0, 0.84, 0.28, 1.0), 12, 2), pill_rect)
		if font != null:
			_draw_shadow_text(font, Vector2(pill_rect.position.x, pill_rect.position.y + 23.0), _hazard_warning_text, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 18, Color.WHITE)
