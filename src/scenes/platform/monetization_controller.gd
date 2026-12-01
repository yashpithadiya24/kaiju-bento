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
		if on_continue.is_valid():
			on_continue.call()
		return
	_pending_mode = "midgame"
	_pending_action = on_continue
	if not platform.request_midgame_ad():
		_pending_mode = ""
		_pending_action = Callable()
		if on_continue.is_valid():
			on_continue.call()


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


func purchase_revive_with_coins() -> bool:
	if _revive_used_this_run or session == null:
		return false
	if not session.spend_coins(REVIVE_COIN_COST):
		return false
	_revive_used_this_run = true
	SaveManager.save_session(session, save_path)
	if platform != null:
		platform.save_session_to_cloud(session)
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


func _on_ad_finished(ad_type: String, rewarded: bool) -> void:
	var mode: String = _pending_mode
	var cb: Callable = _pending_action
	var bonus: int = _pending_bonus_coins
	_pending_mode = ""
	_pending_action = Callable()
	_pending_bonus_coins = 0

	if mode == "midgame":
		if cb.is_valid():
			cb.call()
	elif mode == "double_coins" and ad_type == "rewarded" and rewarded:
		_double_claimed_this_run = true
		_rewarded_watched_on_screen = true
		if session != null:
			session.grant_bonus_coins(bonus)
			SaveManager.save_session(session, save_path)
			if platform != null:
				platform.save_session_to_cloud(session)
		reward_granted.emit("double_coins", bonus)
		if cb.is_valid():
			cb.call(true)
	elif mode == "revive" and ad_type == "rewarded" and rewarded:
		_revive_used_this_run = true
		_rewarded_watched_on_screen = true
		reward_granted.emit("revive_ad", 1)
		if cb.is_valid():
			cb.call(true)
	elif cb.is_valid():
		cb.call(false)


func _on_ad_error(_ad_type: String, _reason: String) -> void:
	var mode: String = _pending_mode
	var cb: Callable = _pending_action
	_pending_mode = ""
	_pending_action = Callable()
	_pending_bonus_coins = 0

	if mode == "midgame":
		if cb.is_valid():
			cb.call()
	elif cb.is_valid():
		cb.call(false)
