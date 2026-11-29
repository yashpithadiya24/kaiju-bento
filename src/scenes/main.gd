extends Control

@onready var safe_area_margin: MarginContainer = $SafeAreaMargin
@onready var top_highway_panel: ColorRect = %TopHighwayPanel
@onready var bottom_bento_panel: ColorRect = %BottomBentoPanel
@onready var bento_grid_placeholder: ColorRect = %BentoGridPlaceholder
@onready var tray_bar: HBoxContainer = %TrayBar


func _ready() -> void:
	_apply_safe_area_margins()
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_apply_safe_area_margins):
		viewport.size_changed.connect(_apply_safe_area_margins)


func _apply_safe_area_margins() -> void:
	if safe_area_margin == null:
		return
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var viewport_size: Vector2 = get_viewport_rect().size
	var margins: Dictionary = compute_safe_margins(safe_area, screen_size, viewport_size)
	safe_area_margin.add_theme_constant_override("margin_left", int(margins["left"]))
	safe_area_margin.add_theme_constant_override("margin_top", int(margins["top"]))
	safe_area_margin.add_theme_constant_override("margin_right", int(margins["right"]))
	safe_area_margin.add_theme_constant_override("margin_bottom", int(margins["bottom"]))


static func compute_safe_margins(
	safe_area: Rect2i,
	screen_size: Vector2i,
	viewport_size: Vector2
) -> Dictionary:
	if screen_size.x <= 0 or screen_size.y <= 0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}
	if safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}

	var scale_x: float = viewport_size.x / float(screen_size.x)
	var scale_y: float = viewport_size.y / float(screen_size.y)

	var left_px: int = maxi(0, safe_area.position.x)
	var top_px: int = maxi(0, safe_area.position.y)
	var right_px: int = maxi(0, screen_size.x - (safe_area.position.x + safe_area.size.x))
	var bottom_px: int = maxi(0, screen_size.y - (safe_area.position.y + safe_area.size.y))

	return {
		"left": int(round(float(left_px) * scale_x)),
		"top": int(round(float(top_px) * scale_y)),
		"right": int(round(float(right_px) * scale_x)),
		"bottom": int(round(float(bottom_px) * scale_y)),
	}
