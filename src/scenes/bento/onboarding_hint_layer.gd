class_name OnboardingHintLayer
extends Control

const CYCLE_DURATION: float = 1.4

var _active: bool = false
var _dismissed_permanently: bool = false
var _elapsed: float = 0.0
var _start_node: Control = null
var _target_node: Control = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 18


func _process(delta: float) -> void:
	if not _active:
		return
	step_hint(delta)


func start_for_stage(stage_id: int, start_control: Control, target_control: Control) -> void:
	_start_node = start_control
	_target_node = target_control
	_elapsed = 0.0
	_active = (stage_id == 1 and not _dismissed_permanently)
	visible = _active
	queue_redraw()


func dismiss() -> void:
	_dismissed_permanently = true
	_active = false
	visible = false
	queue_redraw()


func is_hint_active() -> bool:
	return _active


func step_hint(delta: float) -> void:
	if not _active or delta <= 0.0:
		return
	_elapsed = fmod(_elapsed + delta, CYCLE_DURATION)
	queue_redraw()


func _draw() -> void:
	if not _active or _start_node == null or _target_node == null:
		return
	var p0: Vector2 = (_start_node.global_position + _start_node.size * 0.5) - global_position
	var p1: Vector2 = (_target_node.global_position + _target_node.size * 0.5) - global_position
	var t: float = clampf(_elapsed / CYCLE_DURATION, 0.0, 1.0)
	var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
	var cur: Vector2 = p0.lerp(p1, ease_t)
	var alpha: float = clampf(sin(t * PI) * 1.35, 0.0, 1.0)

	# Dashed guide line + animated glowing pointer puck
	draw_line(p0, p1, Color(1.0, 0.90, 0.35, 0.32 * alpha), 5.0)
	draw_circle(cur, 26.0, Color(1.0, 0.86, 0.25, 0.28 * alpha))
	draw_circle(cur, 15.0, Color(1.0, 0.96, 0.80, 0.95 * alpha))

	var font: Font = ThemeDB.fallback_font
	if font != null:
		var txt: String = "DRAG TO GRID"
		var ts: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 22)
		var pill: Rect2 = Rect2(Vector2(p1.x - ts.x * 0.5 - 16.0, p1.y - 64.0), Vector2(ts.x + 32.0, 38.0))
		draw_style_box(FlavorPalette.make_rounded_box(Color(0.08, 0.10, 0.18, 0.86 * alpha), Color(1.0, 0.88, 0.28, alpha), 10, 2), pill)
		draw_string(font, Vector2(p1.x - ts.x * 0.5, p1.y - 38.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.96, 0.84, alpha))
