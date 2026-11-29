class_name CombatEventBus
extends Node

signal volley_launched(bowl_count: int, total_firepower: int)
signal bowl_hit_kaiju(payload: Dictionary)
signal stage_state_changed(new_state: int)
signal hazard_triggered(event: Dictionary)

var simulator: StageSimulator = null
var highway_viewport: HighwayViewport = null
var chase_active: bool = true

var _display_fullness: float = 0.0
var _last_emitted_state: int = StageSimulator.RunState.ACTIVE


func bind(sim: StageSimulator, hv: HighwayViewport) -> void:
	if highway_viewport != null and highway_viewport.projectiles != null:
		if highway_viewport.projectiles.bowl_impacted.is_connected(_on_bowl_impacted):
			highway_viewport.projectiles.bowl_impacted.disconnect(_on_bowl_impacted)

	simulator = sim
	highway_viewport = hv
	_display_fullness = sim.fullness if sim != null else 0.0
	_last_emitted_state = sim.state if sim != null else StageSimulator.RunState.ACTIVE

	if highway_viewport != null and highway_viewport.projectiles != null:
		highway_viewport.projectiles.clear_all()
		highway_viewport.projectiles.bowl_impacted.connect(_on_bowl_impacted)

	_sync_visuals()


func set_chase_active(active: bool) -> void:
	chase_active = active


func _process(delta: float) -> void:
	if not chase_active:
		return
	step_combat(delta)


func step_combat(delta: float) -> Dictionary:
	if simulator == null or delta <= 0.0:
		return {"state": StageSimulator.RunState.ACTIVE, "hazard_events": []}

	var tick_res: Dictionary = simulator.tick(delta)
	var events: Array = tick_res.get("hazard_events", [])
	for raw_ev: Variant in events:
		hazard_triggered.emit(raw_ev as Dictionary)

	if highway_viewport != null and highway_viewport.backdrop != null:
		highway_viewport.backdrop.speed_multiplier = 1.5 if simulator.sprint_remaining > 0.0 else 1.0

	_sync_visuals()

	if simulator.state == StageSimulator.RunState.DEFEAT_CAUGHT and _last_emitted_state != simulator.state:
		_last_emitted_state = simulator.state
		stage_state_changed.emit(simulator.state)
	elif simulator.state == StageSimulator.RunState.DEFEAT_DEAD_BOARD and _last_emitted_state != simulator.state:
		_last_emitted_state = simulator.state
		stage_state_changed.emit(simulator.state)

	return tick_res


func on_grid_move_applied(result: Dictionary) -> int:
	if simulator == null or highway_viewport == null:
		return 0

	var lines: int = int(result.get("lines_cleared", 0))
	var fp: int = int(result.get("total_firepower", 0))
	var launched: int = 0

	if lines > 0 and fp > 0:
		if highway_viewport.truck != null:
			highway_viewport.truck.trigger_cannon_recoil()
		var flavor: int = _pick_dominant_flavor(result)
		if highway_viewport.projectiles != null:
			launched = highway_viewport.projectiles.launch_volley(
				highway_viewport.get_cannon_muzzle_global(),
				highway_viewport.get_kaiju_mouth_global(),
				fp,
				lines,
				flavor
			)
		volley_launched.emit(launched, fp)
	else:
		_sync_visuals()

	if simulator.state == StageSimulator.RunState.DEFEAT_DEAD_BOARD and _last_emitted_state != simulator.state:
		_last_emitted_state = simulator.state
		stage_state_changed.emit(simulator.state)
	elif simulator.state == StageSimulator.RunState.VICTORY and launched == 0 and _last_emitted_state != simulator.state:
		_finish_victory_visuals()

	return launched


func _on_bowl_impacted(payload: Dictionary) -> void:
	if simulator == null or highway_viewport == null:
		return

	_display_fullness = minf(simulator.fullness, _display_fullness + float(payload.get("firepower", 0)))
	_sync_visuals()

	if highway_viewport.kaiju != null:
		if simulator.state == StageSimulator.RunState.VICTORY and highway_viewport.projectiles.get_active_projectile_count() <= 1:
			_finish_victory_visuals()
		else:
			highway_viewport.kaiju.trigger_chew()

	bowl_hit_kaiju.emit(payload)


func _finish_victory_visuals() -> void:
	_display_fullness = simulator.target_fullness
	_sync_visuals()
	if highway_viewport != null and highway_viewport.kaiju != null:
		highway_viewport.kaiju.trigger_starry_eyed()
	if _last_emitted_state != StageSimulator.RunState.VICTORY:
		_last_emitted_state = StageSimulator.RunState.VICTORY
		stage_state_changed.emit(StageSimulator.RunState.VICTORY)


func _sync_visuals() -> void:
	if simulator == null or highway_viewport == null:
		return
	var cfg: Dictionary = simulator.stage_config
	if highway_viewport.kaiju != null:
		highway_viewport.kaiju.set_boss(str(cfg.get("boss_id", "noodle_rex")), str(cfg.get("boss_name", "Noodle Rex")))
	highway_viewport.set_distance_ratio(simulator.get_distance_ratio())
	if highway_viewport.hud_bar != null:
		highway_viewport.hud_bar.update_status(
			str(cfg.get("boss_name", "Noodle Rex")),
			int(cfg.get("stage_id", 1)),
			_display_fullness,
			simulator.target_fullness,
			simulator.distance,
			simulator.max_distance
		)


func _pick_dominant_flavor(result: Dictionary) -> int:
	var flavors: Dictionary = result.get("cleared_cell_flavors", {})
	for val: Variant in flavors.values():
		var flv: int = int(val)
		if PieceCatalog.is_valid_flavor(flv):
			return flv
	return PieceCatalog.Flavor.BROTH
