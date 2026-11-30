class_name HighwayBackdrop
extends Control

const BASE_ROAD_SPEED: float = 340.0
const SKYLINE_PARALLAX: float = 0.16
const RAIL_PARALLAX: float = 0.45
const ROAD_TOP_RATIO: float = 0.64

var scroll_speed: float = BASE_ROAD_SPEED
var speed_multiplier: float = 1.0

var _road_offset: float = 0.0
var _rail_offset: float = 0.0
var _skyline_offset: float = 0.0
var _speedline_offset: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	step_scroll(delta)


func step_scroll(delta: float) -> void:
	if delta <= 0.0:
		return
	var step_px: float = scroll_speed * maxf(0.2, speed_multiplier) * delta
	_road_offset = fmod(_road_offset + step_px, 160.0)
	_rail_offset = fmod(_rail_offset + step_px * RAIL_PARALLAX, 220.0)
	_skyline_offset = fmod(_skyline_offset + step_px * SKYLINE_PARALLAX, 1080.0)
	_speedline_offset = fmod(_speedline_offset + step_px * 1.45, 260.0)
	queue_redraw()


func get_road_offset() -> float:
	return _road_offset


func get_skyline_offset() -> float:
	return _skyline_offset


func get_road_y() -> float:
	return size.y * ROAD_TOP_RATIO


func _draw() -> void:
	var w: float = maxf(1.0, size.x)
	var h: float = maxf(1.0, size.y)
	var road_y: float = h * ROAD_TOP_RATIO

	var sky_tex: Texture2D = SpriteRegistry.get_sky_texture()
	if sky_tex != null:
		draw_texture_rect(sky_tex, Rect2(0.0, 0.0, w, road_y + 16.0), false)
	else:
		# Sunset sky bands
		draw_rect(Rect2(0.0, 0.0, w, road_y * 0.36), Color(0.14, 0.09, 0.27, 1.0))
		draw_rect(Rect2(0.0, road_y * 0.36, w, road_y * 0.30), Color(0.38, 0.15, 0.36, 1.0))
		draw_rect(Rect2(0.0, road_y * 0.66, w, road_y * 0.20), Color(0.78, 0.29, 0.31, 1.0))
		draw_rect(Rect2(0.0, road_y * 0.86, w, road_y * 0.16), Color(0.95, 0.58, 0.25, 1.0))
		# Sunset disc over Tokyo Bay
		draw_circle(Vector2(w * 0.68, road_y * 0.72), minf(w, h) * 0.13, Color(1.0, 0.82, 0.38, 0.88))

	# Far parallax skyline + bridge silhouettes
	var skyline_tex: Texture2D = SpriteRegistry.get_skyline_texture()
	if skyline_tex != null:
		var sky_h: float = road_y * 0.62
		var sky_w: float = sky_h * (1080.0 / 320.0)
		var sky_x: float = -sky_w + fmod(_skyline_offset, sky_w)
		while sky_x < w + sky_w:
			draw_texture_rect(skyline_tex, Rect2(sky_x, road_y - 8.0 - sky_h, sky_w, sky_h), false)
			sky_x += sky_w
	else:
		var sky_col: Color = Color(0.11, 0.08, 0.20, 0.92)
		var tile_w: float = 360.0
		var x: float = -tile_w + fmod(_skyline_offset, tile_w)
		while x < w + tile_w:
			draw_rect(Rect2(x + 12.0, road_y - 96.0, 48.0, 96.0), sky_col)
			draw_rect(Rect2(x + 70.0, road_y - 142.0, 62.0, 142.0), sky_col)
			draw_rect(Rect2(x + 148.0, road_y - 78.0, 56.0, 78.0), sky_col)
			draw_rect(Rect2(x + 216.0, road_y - 122.0, 44.0, 122.0), sky_col)
			# Suspension tower silhouette
			draw_rect(Rect2(x + 286.0, road_y - 165.0, 14.0, 165.0), sky_col)
			draw_rect(Rect2(x + 324.0, road_y - 165.0, 14.0, 165.0), sky_col)
			draw_rect(Rect2(x + 282.0, road_y - 140.0, 60.0, 10.0), sky_col)
			x += tile_w

	# Bay water strip
	draw_rect(Rect2(0.0, road_y - 18.0, w, 18.0), Color(0.18, 0.22, 0.38, 0.9))

	# Mid parallax guardrails & highway lamps
	draw_rect(Rect2(0.0, road_y - 12.0, w, 8.0), Color(0.68, 0.74, 0.84, 1.0))
	var rail_step: float = 220.0
	var rx: float = -rail_step + _rail_offset
	while rx < w + rail_step:
		draw_rect(Rect2(rx, road_y - 84.0, 7.0, 84.0), Color(0.24, 0.28, 0.40, 1.0))
		draw_rect(Rect2(rx - 14.0, road_y - 86.0, 22.0, 7.0), Color(0.98, 0.88, 0.45, 0.92))
		rx += rail_step

	# Asphalt highway surface
	draw_rect(Rect2(0.0, road_y, w, h - road_y), Color(0.13, 0.15, 0.21, 1.0))
	draw_rect(Rect2(0.0, road_y, w, 5.0), Color(0.96, 0.68, 0.24, 1.0))
	draw_rect(Rect2(0.0, h - 8.0, w, 8.0), Color(0.26, 0.80, 0.92, 0.75))

	# Fast-scrolling dashed lane lines
	var lane_y: float = road_y + (h - road_y) * 0.46
	var dash_period: float = 160.0
	var dx: float = -dash_period + _road_offset
	while dx < w + dash_period:
		draw_rect(Rect2(dx, lane_y, 76.0, 10.0), Color(0.94, 0.94, 0.96, 0.82))
		dx += dash_period

	# Subtle anime speed lines along top & bottom edges
	var sx: float = -260.0 + _speedline_offset
	while sx < w + 260.0:
		draw_line(Vector2(sx, 22.0), Vector2(sx + 92.0, 22.0), Color(1.0, 0.95, 0.82, 0.16), 2.0)
		draw_line(Vector2(sx + 60.0, h - 22.0), Vector2(sx + 165.0, h - 22.0), Color(0.45, 0.90, 1.0, 0.20), 2.0)
		sx += 260.0
