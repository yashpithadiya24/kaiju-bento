class_name StageSimulator
extends RefCounted

enum RunState { ACTIVE = 0, VICTORY = 1, DEFEAT_CAUGHT = 2, DEFEAT_DEAD_BOARD = 3 }

const MAGMA_SPRINT_DURATION: float = 4.0
const MAGMA_SPRINT_SPEED_MULT: float = 1.5
const HAZARD_TELEGRAPH_WINDOW: float = 2.5

var stage_config: Dictionary = {}
var board: BoardState = BoardState.new()
var tray: Array[Dictionary] = []
var state: int = RunState.ACTIVE
var fullness: float = 0.0
var target_fullness: float = 600.0
var distance: float = 100.0
var max_distance: float = 120.0
var approach_speed: float = 2.2
var knockback_per_100_fp: float = 9.0
var hazard_type: String = "road_stomp"
var hazard_interval: float = 18.0
var streak: int = 0
var elapsed_time: float = 0.0
var hazard_timer: float = 0.0
var sprint_remaining: float = 0.0
var freeze_chase_remaining: float = 0.0
var cannon_power_mult: float = 1.0
var broth_heat_bonus: float = 0.0
var turbo_speed_mult: float = 1.0
var _tray_gen: TrayGenerator
var _hazard_rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _init(stage_id: int = 1, seed_value: int = -1, upgrades: Dictionary = {}) -> void:
	var cfg: Dictionary = StageCatalog.get_stage(stage_id)
	if cfg.is_empty(): cfg = StageCatalog.get_stage(1)
	apply_custom_config(cfg)
	cannon_power_mult = maxf(0.1, float(upgrades.get("cannon_power_mult", 1.0)))
	broth_heat_bonus = maxf(0.0, float(upgrades.get("broth_heat_bonus", 0.0)))
	turbo_speed_mult = maxf(0.5, float(upgrades.get("turbo_speed_mult", 1.0)))
	_tray_gen = TrayGenerator.new(seed_value)
	if seed_value >= 0: _hazard_rng.seed = seed_value + 7919
	else: _hazard_rng.randomize()
	tray = _tray_gen.deal_tray(board)

func apply_custom_config(cfg: Dictionary) -> void:
	if cfg.is_empty(): return
	stage_config = cfg.duplicate(true)
	target_fullness = float(stage_config["target_fullness"])
	distance = float(stage_config["start_distance"])
	max_distance = float(stage_config["max_distance"])
	approach_speed = float(stage_config["approach_speed"])
	knockback_per_100_fp = float(stage_config["knockback_per_100_fp"])
	hazard_type = str(stage_config["hazard_type"])
	hazard_interval = float(stage_config["hazard_interval"])

func is_finished() -> bool: return state != RunState.ACTIVE
func get_fullness_ratio() -> float: return 1.0 if target_fullness <= 0.0 else clampf(fullness / target_fullness, 0.0, 1.0)
func get_distance_ratio() -> float: return 0.0 if max_distance <= 0.0 else clampf(distance / max_distance, 0.0, 1.0)
func get_hazard_progress() -> float: return 0.0 if hazard_interval <= 0.0 else clampf(hazard_timer / hazard_interval, 0.0, 1.0)
func is_hazard_telegraphing() -> bool: return state == RunState.ACTIVE and hazard_interval > 0.0 and (hazard_interval - hazard_timer) <= HAZARD_TELEGRAPH_WINDOW

func tick(delta: float) -> Dictionary:
	var hazard_events: Array[Dictionary] = []
	if state != RunState.ACTIVE or delta <= 0.0: return _tick_result(hazard_events)
	elapsed_time += delta
	if freeze_chase_remaining > 0.0:
		freeze_chase_remaining = maxf(0.0, freeze_chase_remaining - delta)
	else:
		var speed_mult: float = MAGMA_SPRINT_SPEED_MULT if sprint_remaining > 0.0 else 1.0
		var effective_speed: float = (approach_speed / turbo_speed_mult) * speed_mult
		distance = maxf(0.0, distance - effective_speed * delta)
	if sprint_remaining > 0.0: sprint_remaining = maxf(0.0, sprint_remaining - delta)
	if hazard_interval > 0.0:
		hazard_timer += delta
		while hazard_timer >= hazard_interval and state == RunState.ACTIVE:
			hazard_timer -= hazard_interval
			var ev: Dictionary = _trigger_hazard()
			if not ev.is_empty(): hazard_events.append(ev)
	if state == RunState.ACTIVE and distance <= 0.0: state = RunState.DEFEAT_CAUGHT
	return _tick_result(hazard_events)

func apply_move(slot_index: int, origin_row: int, origin_col: int) -> Dictionary:
	if state != RunState.ACTIVE or slot_index < 0 or slot_index >= tray.size(): return _rejected_move()
	var piece: Dictionary = tray[slot_index]
	if piece.is_empty(): return _rejected_move()
	var res: Dictionary = GridRules.place_piece(board, piece, origin_row, origin_col, streak, cannon_power_mult, broth_heat_bonus)
	if not bool(res["placed"]):
		res["state"] = state; res["fullness"] = fullness; res["distance"] = distance; res["tray_refilled"] = false
		return res
	tray[slot_index] = {}
	streak = int(res["new_streak"])
	var fp: int = int(res["total_firepower"])
	if fp > 0:
		fullness = minf(target_fullness, fullness + float(fp))
		distance = minf(max_distance, distance + (float(fp) / 100.0) * knockback_per_100_fp)
	var tray_refilled: bool = false
	if fullness >= target_fullness:
		state = RunState.VICTORY
	else:
		if not TrayGenerator.has_remaining_pieces(tray):
			tray = _tray_gen.deal_tray(board)
			tray_refilled = true
		if TrayGenerator.is_game_over(board, tray): state = RunState.DEFEAT_DEAD_BOARD
	res["state"] = state; res["fullness"] = fullness; res["distance"] = distance; res["tray_refilled"] = tray_refilled
	return res

func apply_booster(booster_id: String) -> Dictionary:
	if state != RunState.ACTIVE: return {"applied": false}
	match booster_id:
		"tray_reroll":
			tray = _tray_gen.deal_tray(board)
			return {"applied": true, "type": "tray_reroll", "tray_refilled": true}
		"mega_bowl":
			var fp: int = int(round(260.0 * cannon_power_mult))
			fullness = minf(target_fullness, fullness + float(fp))
			distance = minf(max_distance, distance + (float(fp) / 100.0) * knockback_per_100_fp)
			if fullness >= target_fullness: state = RunState.VICTORY
			return {"applied": true, "type": "mega_bowl", "total_firepower": fp, "lines_cleared": 2, "state": state}
		"turbo_freeze":
			freeze_chase_remaining = 8.0
			return {"applied": true, "type": "turbo_freeze", "duration": 8.0}
		_:
			return {"applied": false}

func _trigger_hazard() -> Dictionary:
	match hazard_type:
		"road_stomp": return {"type": "road_stomp"}
		"freeze_cell":
			var target: Vector2i = _pick_unfrozen_empty_cell()
			if target.x >= 0:
				board.set_cell_frozen(target.y, target.x, true)
				if TrayGenerator.is_game_over(board, tray): state = RunState.DEFEAT_DEAD_BOARD
				return {"type": "freeze_cell", "cell": target}
			return {}
		"magma_sprint":
			sprint_remaining = MAGMA_SPRINT_DURATION
			var bonus_cell: Vector2i = _pick_non_bonus_cell()
			if bonus_cell.x >= 0: board.set_cell_bonus(bonus_cell.y, bonus_cell.x, true)
			return {"type": "magma_sprint", "cell": bonus_cell, "sprint_duration": MAGMA_SPRINT_DURATION}
		_: return {}

func _pick_unfrozen_empty_cell() -> Vector2i:
	var candidates: Array[Vector2i] = []
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if board.is_cell_empty(r, c): candidates.append(Vector2i(c, r))
	return Vector2i(-1, -1) if candidates.is_empty() else candidates[_hazard_rng.randi_range(0, candidates.size() - 1)]

func _pick_non_bonus_cell() -> Vector2i:
	var candidates: Array[Vector2i] = []
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if not board.is_cell_frozen(r, c) and not board.is_cell_bonus(r, c): candidates.append(Vector2i(c, r))
	return Vector2i(-1, -1) if candidates.is_empty() else candidates[_hazard_rng.randi_range(0, candidates.size() - 1)]

func _tick_result(hazard_events: Array[Dictionary]) -> Dictionary:
	return {"state": state, "distance": distance, "fullness": fullness, "hazard_events": hazard_events}
func _rejected_move() -> Dictionary:
	return {"placed": false, "total_firepower": 0, "lines_cleared": 0, "state": state, "fullness": fullness, "distance": distance, "tray_refilled": false}
