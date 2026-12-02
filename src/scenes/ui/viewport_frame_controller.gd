class_name ViewportFrameController
extends Node

const TARGET_ASPECT: float = 1080.0 / 1920.0
const WIDE_TRIGGER_ASPECT: float = 0.72
const LANDSCAPE_ASPECT_THRESHOLD: float = 1.05
const PORTRAIT_SCALE_SIZE: Vector2i = Vector2i(1080, 1920)
const LANDSCAPE_SCALE_SIZE: Vector2i = Vector2i(1920, 1080)

var _side_art: Control = null


class SideArtLayer extends Control:
	var side_pad: int = 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if side_pad <= 0:
			return
		var w: float = maxf(1.0, size.x)
		var h: float = maxf(1.0, size.y)
		var sky_tex: Texture2D = SpriteRegistry.get_sky_texture()
		if sky_tex != null:
			draw_texture_rect(sky_tex, Rect2(0.0, 0.0, w, h), false, Color(0.55, 0.45, 0.65, 1.0))
		else:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.09, 0.07, 0.16, 1.0))
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.06, 0.12, 0.64))
		var left_x: float = float(side_pad)
		var right_x: float = w - float(side_pad)
		draw_line(Vector2(left_x, 0.0), Vector2(left_x, h), Color(0.98, 0.74, 0.24, 0.85), 4.0)
		draw_line(Vector2(right_x, 0.0), Vector2(right_x, h), Color(0.28, 0.88, 0.98, 0.85), 4.0)


func mount_on(main_root: Control) -> void:
	if main_root == null or _side_art != null:
		return
	var layer: SideArtLayer = SideArtLayer.new()
	layer.name = "DesktopSideArt"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_root.add_child(layer)
	main_root.move_child(layer, 1)
	_side_art = layer


static func is_landscape_mode(viewport_size: Vector2) -> bool:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return false
	return viewport_size.x > viewport_size.y * LANDSCAPE_ASPECT_THRESHOLD


static func get_target_content_scale_size(window_size: Vector2i) -> Vector2i:
	if window_size.x <= 0 or window_size.y <= 0:
		return PORTRAIT_SCALE_SIZE
	return LANDSCAPE_SCALE_SIZE if window_size.x > int(round(float(window_size.y) * LANDSCAPE_ASPECT_THRESHOLD)) else PORTRAIT_SCALE_SIZE


func apply_responsive_layout(
	root_split: BoxContainer,
	safe_margin: MarginContainer,
	base_margins: Dictionary,
	viewport_size: Vector2
) -> bool:
	var fallback_px: Vector2i = Vector2i(int(round(viewport_size.x)), int(round(viewport_size.y)))
	var target_scale: Vector2i = get_target_content_scale_size(fallback_px)
	if is_inside_tree():
		var win: Window = get_window()
		if win != null:
			var win_px: Vector2i = win.size if win.size.x > 0 and win.size.y > 0 else fallback_px
			target_scale = get_target_content_scale_size(win_px)
			if win.content_scale_size != target_scale:
				win.content_scale_size = target_scale

	var landscape: bool = (target_scale == LANDSCAPE_SCALE_SIZE)
	if root_split != null:
		root_split.vertical = not landscape
		if root_split.get_child_count() >= 2:
			var top_panel: Control = root_split.get_child(0) as Control
			var bottom_panel: Control = root_split.get_child(1) as Control
			if top_panel != null:
				top_panel.size_flags_stretch_ratio = 4.7 if landscape else 4.0
			if bottom_panel != null:
				bottom_panel.size_flags_stretch_ratio = 5.3 if landscape else 6.0
		var pc_hint: Control = root_split.get_node_or_null("BottomBentoPanel/BentoMargin/BentoLayout/PcControlsHint") as Control
		if pc_hint != null:
			pc_hint.visible = landscape

	if safe_margin != null:
		safe_margin.add_theme_constant_override("margin_left", 0 if landscape else int(base_margins.get("left", 0)))
		safe_margin.add_theme_constant_override("margin_right", 0 if landscape else int(base_margins.get("right", 0)))
		safe_margin.add_theme_constant_override("margin_top", 0 if landscape else int(base_margins.get("top", 0)))
		safe_margin.add_theme_constant_override("margin_bottom", 0 if landscape else int(base_margins.get("bottom", 0)))

	if _side_art != null:
		(_side_art as SideArtLayer).side_pad = 0
		_side_art.visible = false
	return landscape


func update_framing(safe_margin: MarginContainer, base_margins: Dictionary, viewport_size: Vector2) -> int:
	var side_pad: int = compute_desktop_side_padding(viewport_size)
	if safe_margin != null:
		safe_margin.add_theme_constant_override("margin_left", int(base_margins.get("left", 0)) + side_pad)
		safe_margin.add_theme_constant_override("margin_right", int(base_margins.get("right", 0)) + side_pad)
	if _side_art != null:
		(_side_art as SideArtLayer).side_pad = side_pad
		_side_art.visible = side_pad > 0
		_side_art.queue_redraw()
	return side_pad


static func compute_desktop_side_padding(viewport_size: Vector2) -> int:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return 0
	var aspect: float = viewport_size.x / viewport_size.y
	if aspect <= WIDE_TRIGGER_ASPECT:
		return 0
	var playfield_w: float = minf(viewport_size.x, viewport_size.y * TARGET_ASPECT)
	return maxi(0, int(floor((viewport_size.x - playfield_w) * 0.5)))
