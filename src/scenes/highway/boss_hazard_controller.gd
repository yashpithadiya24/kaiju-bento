class_name BossHazardController
extends Node

const TRAY_SHAKE_DURATION: float = 0.45
const TRAY_SHAKE_AMPLITUDE: float = 14.0

var simulator: StageSimulator = null
var combat_bus: CombatEventBus = null
var highway_viewport: HighwayViewport = null
var grid_view: BentoGridView = null
var tray_bar: Control = null
var feedback_layer: BentoFeedbackLayer = null
var charge_orbs: ChargeOrbLayer = null

var _tray_shake_timer: float = 0.0
var _tray_base_x: float = 0.0
var _has_base_x: bool = false
var _last_hazard_type: String = ""


func bind(
	sim: StageSimulator,
	bus: CombatEventBus,
	hv: HighwayViewport,
	grid: BentoGridView,
	tray: Control,
	feedback: BentoFeedbackLayer
) -> void:
	if combat_bus != null and combat_bus.hazard_triggered.is_connected(_on_hazard_triggered):
		combat_bus.hazard_triggered.disconnect(_on_hazard_triggered)

	simulator = sim
	combat_bus = bus
	highway_viewport = hv
	grid_view = grid
	tray_bar = tray
	feedback_layer = feedback
	_tray_shake_timer = 0.0
	_last_hazard_type = ""
	if tray_bar != null:
		_tray_base_x = tray_bar.position.x
		_has_base_x = true

	if combat_bus != null:
		combat_bus.hazard_triggered.connect(_on_hazard_triggered)

	_sync_telegraph()


func bind_charge_orbs(layer: ChargeOrbLayer) -> void:
	charge_orbs = layer


func _process(delta: float) -> void:
	step_hazards(delta)


func step_hazards(delta: float) -> void:
	if delta > 0.0 and _tray_shake_timer > 0.0:
		_tray_shake_timer = maxf(0.0, _tray_shake_timer - delta)
		if tray_bar != null and _has_base_x:
			if _tray_shake_timer <= 0.0:
				tray_bar.position.x = _tray_base_x
			else:
				var decay: float = _tray_shake_timer / TRAY_SHAKE_DURATION
				tray_bar.position.x = _tray_base_x + sin(_tray_shake_timer * 55.0) * TRAY_SHAKE_AMPLITUDE * decay
	_sync_telegraph()


func is_tray_shaking() -> bool:
	return _tray_shake_timer > 0.0


func get_last_hazard_type() -> String:
	return _last_hazard_type


func on_move_applied(result: Dictionary) -> void:
	if feedback_layer == null or grid_view == null:
		return
	var thawed: Array = result.get("thawed_cells", [])
	if not thawed.is_empty():
		var first_cell: Vector2i = thawed[0] as Vector2i
		var pos: Vector2 = grid_view.global_position + grid_view.get_cell_rect(first_cell.y, first_cell.x).get_center()
		feedback_layer.spawn_floating_label("ICE THAWED!", pos, Color(0.55, 0.94, 1.0, 1.0))
	if bool(result.get("bonus_triggered", false)):
		var center: Vector2 = grid_view.global_position + grid_view.size * 0.5 + Vector2(0.0, -48.0)
		feedback_layer.spawn_floating_label("2x SPICY BOOST!", center, Color(1.0, 0.86, 0.22, 1.0))


func _on_hazard_triggered(event: Dictionary) -> void:
	var htype: String = str(event.get("type", ""))
	_last_hazard_type = htype
	var ribbon_pos: Vector2 = highway_viewport.global_position + highway_viewport.size * Vector2(0.5, 0.52) if highway_viewport != null else Vector2(540.0, 320.0)
	match htype:
		"road_stomp":
			_tray_shake_timer = TRAY_SHAKE_DURATION
			if tray_bar != null and not _has_base_x: _tray_base_x = tray_bar.position.x; _has_base_x = true
			if feedback_layer != null and tray_bar != null:
				feedback_layer.spawn_floating_label("ROAD STOMP!", tray_bar.global_position + Vector2(tray_bar.size.x * 0.5, -16.0), Color(1.0, 0.65, 0.22, 1.0))
			if charge_orbs != null: charge_orbs.spawn_extruded_ribbon("ROAD STOMP!", ribbon_pos, Color(1.0, 0.65, 0.22, 1.0))
		"freeze_cell":
			if grid_view != null: grid_view.queue_redraw()
			if feedback_layer != null and grid_view != null:
				var cell: Vector2i = event.get("cell", Vector2i(3, 3)) as Vector2i
				feedback_layer.spawn_floating_label("FROST LOCK!", grid_view.global_position + grid_view.get_cell_rect(cell.y, cell.x).get_center(), Color(0.50, 0.90, 1.0, 1.0))
			if charge_orbs != null: charge_orbs.spawn_extruded_ribbon("FROST LOCK!", ribbon_pos, Color(0.50, 0.90, 1.0, 1.0))
		"magma_sprint":
			if grid_view != null: grid_view.queue_redraw()
			if feedback_layer != null and grid_view != null:
				var cell: Vector2i = event.get("cell", Vector2i(3, 3)) as Vector2i
				feedback_layer.spawn_floating_label("MAGMA SPRINT! 2x TILE!", grid_view.global_position + grid_view.get_cell_rect(cell.y, cell.x).get_center(), Color(1.0, 0.45, 0.18, 1.0))
			if charge_orbs != null: charge_orbs.spawn_extruded_ribbon("MAGMA SPRINT!", ribbon_pos, Color(1.0, 0.45, 0.18, 1.0))


func _sync_telegraph() -> void:
	if simulator == null or highway_viewport == null or highway_viewport.hud_bar == null:
		return
	var active: bool = simulator.is_hazard_telegraphing()
	var text: String = ""
	if active:
		match simulator.hazard_type:
			"road_stomp":
				text = "ROAD STOMP INCOMING!"
			"freeze_cell":
				text = "FROST LOCK INCOMING!"
			"magma_sprint":
				text = "MAGMA SPRINT INCOMING!"
	highway_viewport.hud_bar.set_hazard_warning(text, simulator.get_hazard_progress(), active)
