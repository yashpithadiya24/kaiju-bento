class_name HighwayViewport
extends Control

signal mute_button_pressed()
signal pause_button_pressed()

var backdrop: HighwayBackdrop = null
var truck: MechTruckActor = null
var kaiju: KaijuActor = null
var projectiles: RamenProjectileLayer = null
var hud_bar: ChaseHudBar = null
var mute_button: Button = null
var pause_button: Button = null
var _distance_ratio: float = 0.85
var _muted_display: bool = false


class HudIconButton extends Button:
	var icon_type: String = "pause"
	var muted_state: bool = false

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if icon_type == "pause":
			draw_rect(Rect2(c.x - 8.0, c.y - 10.0, 5.5, 20.0), Color.WHITE)
			draw_rect(Rect2(c.x + 2.5, c.y - 10.0, 5.5, 20.0), Color.WHITE)
		else:
			var body_col: Color = Color(0.85, 0.88, 0.95, 1.0) if muted_state else Color.WHITE
			draw_rect(Rect2(c.x - 12.0, c.y - 5.0, 6.0, 10.0), body_col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-6.0, -5.0), c + Vector2(2.0, -11.0),
				c + Vector2(2.0, 11.0), c + Vector2(-6.0, 5.0)
			]), body_col)
			if muted_state:
				draw_line(c + Vector2(-11.0, -11.0), c + Vector2(12.0, 11.0), Color(1.0, 0.26, 0.28, 1.0), 3.5)
			else:
				draw_arc(c + Vector2(2.0, 0.0), 7.0, -0.8, 0.8, 10, Color(0.45, 0.92, 1.0, 1.0), 2.5, true)
				draw_arc(c + Vector2(2.0, 0.0), 12.0, -0.75, 0.75, 12, Color(0.45, 0.92, 1.0, 0.85), 2.5, true)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	ensure_children()
	if not resized.is_connected(_layout_actors):
		resized.connect(_layout_actors)
	_layout_actors()


func ensure_children() -> void:
	if backdrop == null:
		backdrop = HighwayBackdrop.new()
		backdrop.name = "HighwayBackdrop"
		backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(backdrop)

	if truck == null:
		truck = MechTruckActor.new()
		truck.name = "MechTruckActor"
		add_child(truck)

	if kaiju == null:
		kaiju = KaijuActor.new()
		kaiju.name = "KaijuActor"
		add_child(kaiju)

	if projectiles == null:
		projectiles = RamenProjectileLayer.new()
		projectiles.name = "RamenProjectileLayer"
		projectiles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(projectiles)

	if hud_bar == null:
		hud_bar = ChaseHudBar.new()
		hud_bar.name = "ChaseHudBar"
		hud_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		hud_bar.offset_bottom = ChaseHudBar.HUD_STRIP_HEIGHT
		add_child(hud_bar)

	if pause_button == null:
		pause_button = _make_icon_btn("HudPauseButton", "pause", "Pause (P / Esc)", -124.0, -76.0, Color(0.92, 0.64, 0.22, 0.95))
		pause_button.pressed.connect(func() -> void: pause_button_pressed.emit())

	if mute_button == null:
		mute_button = _make_icon_btn("HudMuteButton", "mute", "Toggle Audio (M)", -64.0, -16.0, Color(0.45, 0.85, 1.0, 0.95))
		mute_button.pressed.connect(func() -> void: mute_button_pressed.emit())

	_layout_actors()


func _make_icon_btn(node_name: String, kind: String, tip: String, left_off: float, right_off: float, border_col: Color) -> Button:
	var btn: HudIconButton = HudIconButton.new()
	btn.name = node_name
	btn.icon_type = kind
	btn.text = ""
	btn.tooltip_text = tip
	btn.focus_mode = Control.FOCUS_NONE
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.offset_left = left_off
	btn.offset_right = right_off
	btn.offset_top = 8.0
	btn.offset_bottom = 56.0
	btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(Color(0.14, 0.18, 0.28, 0.92), border_col, 10, 2))
	btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(Color(0.22, 0.28, 0.42, 0.96), Color.WHITE, 10, 2))
	add_child(btn)
	return btn


func set_muted_display(muted: bool) -> void:
	_muted_display = muted
	if mute_button is HudIconButton:
		(mute_button as HudIconButton).muted_state = muted
		mute_button.queue_redraw()


func is_muted_display() -> bool:
	return _muted_display


func _layout_actors() -> void:
	var w: float = maxf(320.0, size.x)
	var h: float = maxf(240.0, size.y)
	var road_y: float = backdrop.get_road_y() if backdrop != null else h * 0.64

	if truck != null:
		var truck_w: float = clampf(w * 0.24, 180.0, 260.0)
		var truck_h: float = truck_w * 0.68
		truck.size = Vector2(truck_w, truck_h)
		truck.position = Vector2(w * 0.08, road_y - truck_h * 0.58)

	if kaiju != null:
		var kaiju_size: float = clampf(w * 0.26, 190.0, 280.0)
		kaiju.size = Vector2(kaiju_size, kaiju_size)
		kaiju.position = Vector2(lerpf(w * 0.30, w * 0.70, _distance_ratio), road_y - kaiju_size * 0.64)

	if hud_bar != null:
		hud_bar.offset_bottom = ChaseHudBar.HUD_STRIP_HEIGHT


func set_distance_ratio(ratio: float) -> void:
	_distance_ratio = clampf(ratio, 0.0, 1.0)
	_layout_actors()


func get_kaiju_x() -> float: return kaiju.position.x if kaiju != null else 0.0
func get_cannon_muzzle_global() -> Vector2: return global_position + size * Vector2(0.25, 0.5) if truck == null else truck.get_cannon_muzzle_global()
func get_kaiju_mouth_global() -> Vector2: return global_position + size * Vector2(0.75, 0.45) if kaiju == null else kaiju.get_mouth_target_global()


func sync_from_simulator(sim: StageSimulator) -> void:
	if sim == null: return
	var b_id: String = str(sim.stage_config.get("boss_id", "noodle_rex"))
	var b_name: String = str(sim.stage_config.get("boss_name", "Noodle Rex"))
	var st_id: int = int(sim.stage_config.get("stage_id", 1))
	if kaiju != null:
		kaiju.set_boss(b_id, b_name)
		if sim.state == StageSimulator.RunState.VICTORY: kaiju.trigger_starry_eyed()
		elif sim.state == StageSimulator.RunState.ACTIVE and kaiju.get_expression() == KaijuActor.KaijuExpression.STARRY_EYED:
			kaiju.set_expression(KaijuActor.KaijuExpression.HANGRY)
	set_distance_ratio(sim.get_distance_ratio())
	if hud_bar != null:
		hud_bar.update_status(b_name, st_id, sim.fullness, sim.target_fullness, sim.distance, sim.max_distance)


func step_scene(delta: float) -> void:
	if backdrop != null: backdrop.step_scroll(delta)
	if truck != null: truck.step_animation(delta)
	if kaiju != null: kaiju.step_animation(delta)
	if projectiles != null: projectiles.step_projectiles(delta)
