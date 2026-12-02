class_name MonetizationController
extends Node

signal reward_granted(reward_id: String, amount: int)

const REVIVE_COIN_COST: int = 50

var platform: PlatformBridge = null
var session: CampaignSession = null
var save_path: String = SaveManager.DEFAULT_SAVE_PATH

var _double_claimed_this_run: bool = false
var _revive_used_this_run: bool = false
var _rewarded_watched_on_screen: bool = false
var _pending_action: Callable = Callable()
var _pending_mode: String = ""
var _pending_bonus_coins: int = 0
var _pending_item_id: String = ""


func bind(bridge: PlatformBridge, sess: CampaignSession, path: String) -> void:
	if platform != null:
		if platform.ad_finished.is_connected(_on_ad_finished):
			platform.ad_finished.disconnect(_on_ad_finished)
		if platform.ad_error.is_connected(_on_ad_error):
			platform.ad_error.disconnect(_on_ad_error)
	platform = bridge
	session = sess
	save_path = path
	if platform != null:
		platform.ad_finished.connect(_on_ad_finished)
		platform.ad_error.connect(_on_ad_error)


func reset_run_flags() -> void:
	_double_claimed_this_run = false
	_revive_used_this_run = false
	_rewarded_watched_on_screen = false


func can_double_coins() -> bool:
	return not _double_claimed_this_run


func can_revive() -> bool:
	return not _revive_used_this_run


func run_midgame_then(on_continue: Callable) -> void:
	if _rewarded_watched_on_screen or platform == null:
		_rewarded_watched_on_screen = false
		if on_continue.is_valid(): on_continue.call()
		return
	_pending_mode = "midgame"
	_pending_action = on_continue
	if not platform.request_midgame_ad():
		_pending_mode = ""
		_pending_action = Callable()
		if on_continue.is_valid(): on_continue.call()


func request_double_coins(base_coins: int, on_result: Callable) -> bool:
	if _double_claimed_this_run or base_coins <= 0 or platform == null:
		return false
	_pending_mode = "double_coins"
	_pending_bonus_coins = base_coins
	_pending_action = on_result
	return platform.request_rewarded_ad()


func request_revive_via_ad(on_result: Callable) -> bool:
	if _revive_used_this_run or platform == null:
		return false
	_pending_mode = "revive"
	_pending_action = on_result
	return platform.request_rewarded_ad()


func request_store_reward(reward_kind: String, item_id: String, on_result: Callable) -> bool:
	if platform == null or item_id.is_empty():
		return false
	if reward_kind != "upgrade" and reward_kind != "booster":
		return false
	_pending_mode = "store_" + reward_kind
	_pending_item_id = item_id
	_pending_action = on_result
	return platform.request_rewarded_ad()


func request_midgame_booster_ad(booster_id: String, on_result: Callable) -> bool:
	if platform == null or StoreCatalog.get_booster_info(booster_id).is_empty():
		return false
	_pending_mode = "midgame_booster"
	_pending_item_id = booster_id
	_pending_action = on_result
	return platform.request_rewarded_ad()


func purchase_revive_with_coins() -> bool:
	if _revive_used_this_run or session == null or not session.spend_coins(REVIVE_COIN_COST):
		return false
	_revive_used_this_run = true
	_save_session()
	reward_granted.emit("revive_coins", REVIVE_COIN_COST)
	return true


static func apply_revive_to_simulator(sim: StageSimulator) -> void:
	if sim == null:
		return
	sim.state = StageSimulator.RunState.ACTIVE
	sim.distance = maxf(sim.distance, sim.max_distance * 0.65)
	for r: int in range(BoardState.GRID_SIZE):
		for c: int in range(BoardState.GRID_SIZE):
			if sim.board.is_cell_frozen(r, c):
				sim.board.set_cell_frozen(r, c, false)
	if TrayGenerator.is_game_over(sim.board, sim.tray):
		sim.board.clear_board()
		var gen: TrayGenerator = TrayGenerator.new()
		sim.tray = gen.deal_tray(sim.board)


func _save_session() -> void:
	if session == null:
		return
	SaveManager.save_session(session, save_path)
	if platform != null:
		platform.save_session_to_cloud(session)


func _on_ad_finished(ad_type: String, rewarded: bool) -> void:
	var mode: String = _pending_mode
	var cb: Callable = _pending_action
	var bonus: int = _pending_bonus_coins
	var item_id: String = _pending_item_id
	_pending_mode = ""
	_pending_action = Callable()
	_pending_bonus_coins = 0
	_pending_item_id = ""

	if mode == "midgame":
		if cb.is_valid(): cb.call()
	elif mode == "double_coins" and ad_type == "rewarded" and rewarded:
		_double_claimed_this_run = true
		_rewarded_watched_on_screen = true
		if session != null:
			session.grant_bonus_coins(bonus)
			_save_session()
		reward_granted.emit("double_coins", bonus)
		if cb.is_valid(): cb.call(true)
	elif mode == "revive" and ad_type == "rewarded" and rewarded:
		_revive_used_this_run = true
		_rewarded_watched_on_screen = true
		reward_granted.emit("revive_ad", 1)
		if cb.is_valid(): cb.call(true)
	elif mode == "store_upgrade" and ad_type == "rewarded" and rewarded:
		_rewarded_watched_on_screen = true
		var granted: bool = session != null and bool(session.grant_free_upgrade(item_id).get("granted", false))
		if granted:
			_save_session()
			reward_granted.emit("store_upgrade", 1)
		if cb.is_valid(): cb.call(granted)
	elif mode == "store_booster" and ad_type == "rewarded" and rewarded:
		_rewarded_watched_on_screen = true
		var ok_b: bool = session != null and session.add_booster(item_id, 1) > 0
		if ok_b:
			_save_session()
			reward_granted.emit("store_booster", 1)
		if cb.is_valid(): cb.call(ok_b)
	elif mode == "midgame_booster" and ad_type == "rewarded" and rewarded:
		_rewarded_watched_on_screen = true
		reward_granted.emit("midgame_booster", 1)
		if cb.is_valid(): cb.call(true)
	elif cb.is_valid():
		cb.call(false)


func _on_ad_error(_ad_type: String, _reason: String) -> void:
	var mode: String = _pending_mode
	var cb: Callable = _pending_action
	_pending_mode = ""
	_pending_action = Callable()
	_pending_bonus_coins = 0
	_pending_item_id = ""
	if mode == "midgame":
		if cb.is_valid(): cb.call()
	elif cb.is_valid():
		cb.call(false)
