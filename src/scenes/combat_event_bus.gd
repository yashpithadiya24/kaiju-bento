class_name CombatEventBus
extends Node

signal volley_launched(bowl_count: int, total_firepower: int)
signal bowl_hit_kaiju(payload: Dictionary)
signal stage_state_changed(new_state: int)
signal hazard_triggered(event: Dictionary)

var simulator: StageSimulator = null
var highway_viewport: HighwayViewport = null
var juice_fx: JuiceFxLayer = null
var charge_orbs: ChargeOrbLayer = null
var grid_view: BentoGridView = null
var audio: AudioHapticsManager = null
var platform: PlatformBridge = null
var chase_active: bool = true

var _display_fullness: float = 0.0
var _last_emitted_state: int = StageSimulator.RunState.ACTIVE
var _was_muted_before_ad: bool = false
var _was_chasing_before_ad: bool = false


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


func bind_juice(fx: JuiceFxLayer) -> void:
	juice_fx = fx


func bind_charge_orbs(layer: ChargeOrbLayer, gv: BentoGridView) -> void:
	charge_orbs = layer; grid_view = gv


func bind_audio(mgr: AudioHapticsManager) -> void:
	audio = mgr


func bind_platform(bridge: PlatformBridge) -> void:
	if platform != null:
		if platform.ad_started.is_connected(_on_ad_started):
			platform.ad_started.disconnect(_on_ad_started)
		if platform.ad_finished.is_connected(_on_ad_ended):
			platform.ad_finished.disconnect(_on_ad_ended)
		if platform.ad_error.is_connected(_on_ad_ended):
			platform.ad_error.disconnect(_on_ad_ended)
	platform = bridge
	if platform != null:
		platform.ad_started.connect(_on_ad_started)
		platform.ad_finished.connect(_on_ad_ended)
		platform.ad_error.connect(_on_ad_ended)


func _on_ad_started(_ad_type: String) -> void:
	_was_chasing_before_ad = chase_active
	set_chase_active(false)
	_was_muted_before_ad = audio.is_muted() if audio != null else false
	if audio != null:
		audio.set_muted(true)


func _on_ad_ended(_ad_type: String, _arg2: Variant) -> void:
	if audio != null and not _was_muted_before_ad:
		audio.set_muted(false)
	if _was_chasing_before_ad and simulator != null and not simulator.is_finished():
		set_chase_active(true)


func set_chase_active(active: bool) -> void:
	chase_active = active


func _process(delta: float) -> void:
	if not chase_active:
		return
	step_combat(delta)


func step_combat(delta: float) -> Dictionary:
	if simulator == null or delta <= 0.0:
		return {"state": StageSimulator.RunState.ACTIVE, "hazard_events": []}
	if juice_fx != null and juice_fx.is_hit_stop_active():
		return {"state": simulator.state, "hazard_events": []}

	var tick_res: Dictionary = simulator.tick(delta)
	var events: Array = tick_res.get("hazard_events", [])
	for raw_ev: Variant in events:
		hazard_triggered.emit(raw_ev as Dictionary)

	if highway_viewport != null and highway_viewport.backdrop != null:
		highway_viewport.backdrop.speed_multiplier = 1.5 if simulator.sprint_remaining > 0.0 else 1.0
	if juice_fx != null:
		juice_fx.set_danger_intensity(simulator.get_distance_ratio() if simulator.state == StageSimulator.RunState.ACTIVE else 1.0)

	_sync_visuals()

	if simulator.state == StageSimulator.RunState.DEFEAT_CAUGHT and _last_emitted_state != simulator.state:
		_emit_defeat(simulator.state)
	elif simulator.state == StageSimulator.RunState.DEFEAT_DEAD_BOARD and _last_emitted_state != simulator.state:
		_emit_defeat(simulator.state)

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
		if juice_fx != null:
			if lines >= 2:
				juice_fx.trigger_hit_stop(JuiceFxLayer.DEFAULT_HIT_STOP)
			juice_fx.trigger_camera_recoil(8.0 + float(lines) * 3.0, 0.22)
			juice_fx.spawn_steam_broth_burst(highway_viewport.get_cannon_muzzle_global(), flavor, 10)
			var callout: String = JuiceFxLayer.pick_comic_callout(result)
			if not callout.is_empty():
				juice_fx.spawn_comic_popup(callout, highway_viewport.global_position + Vector2(highway_viewport.size.x * 0.5, highway_viewport.size.y * 0.45))
		if charge_orbs != null:
			if grid_view != null:
				charge_orbs.spawn_tile_to_cannon_orbs(result.get("cleared_cells", []), result.get("cleared_cell_flavors", {}), grid_view, highway_viewport.get_cannon_muzzle_global())
			if lines >= 2 or int(result.get("new_streak", 0)) >= 2:
				charge_orbs.spawn_extruded_ribbon(JuiceFxLayer.pick_comic_callout(result), highway_viewport.global_position + highway_viewport.size * Vector2(0.5, 0.34))
		if audio != null:
			audio.play_sfx("clear")
			audio.play_sfx("cannon")
			audio.trigger_haptic(38 if lines >= 2 else 22)
		if platform != null and (lines >= 3 or int(result.get("same_flavor_lines", 0)) >= 1):
			platform.notify_happytime()
		volley_launched.emit(launched, fp)
	else:
		if bool(result.get("placed", false)) and audio != null:
			audio.play_sfx("snap")
			audio.trigger_haptic(12)
		_sync_visuals()

	if simulator.state == StageSimulator.RunState.DEFEAT_DEAD_BOARD and _last_emitted_state != simulator.state:
		_emit_defeat(simulator.state)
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

	if juice_fx != null:
		juice_fx.spawn_steam_broth_burst(highway_viewport.get_kaiju_mouth_global(), int(payload.get("flavor", PieceCatalog.Flavor.BROTH)), 12)
		juice_fx.trigger_camera_recoil(5.5, 0.14)
	if audio != null:
		audio.play_sfx("slurp")
		audio.trigger_haptic(16)

	bowl_hit_kaiju.emit(payload)


func _finish_victory_visuals() -> void:
	_display_fullness = simulator.target_fullness
	_sync_visuals()
	if highway_viewport != null and highway_viewport.kaiju != null:
		highway_viewport.kaiju.trigger_starry_eyed()
	if _last_emitted_state != StageSimulator.RunState.VICTORY:
		_last_emitted_state = StageSimulator.RunState.VICTORY
		if platform != null:
			platform.notify_gameplay_stop()
			platform.notify_happytime()
		if audio != null:
			audio.play_sfx("victory")
			audio.trigger_haptic(55)
		stage_state_changed.emit(StageSimulator.RunState.VICTORY)


func _emit_defeat(defeat_state: int) -> void:
	_last_emitted_state = defeat_state
	if platform != null:
		platform.notify_gameplay_stop()
	if audio != null:
		audio.play_sfx("defeat")
		audio.trigger_haptic(45)
	stage_state_changed.emit(defeat_state)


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
