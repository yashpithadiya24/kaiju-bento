class_name StorePanelBuilder
extends RefCounted

const TAB_LABELS: Array[Array] = [
	["upgrades", "UPGRADES"],
	["boosters", "BOOSTERS"],
	["skins", "SKINS"],
]


static func populate(
	content: VBoxContainer,
	session: CampaignSession,
	active_tab: String,
	callbacks: Dictionary
) -> void:
	if content == null or session == null:
		return
	_add_label(content, "MECH-TRUCK STORE", 40, Color(1.0, 0.86, 0.30, 1.0))
	_add_label(content, "COINS: %d" % session.coins, 24, Color(0.45, 0.92, 1.0, 1.0))
	_add_tab_bar(content, active_tab, callbacks.get("on_tab", Callable()) as Callable)

	match active_tab:
		"boosters":
			_populate_boosters(content, session, callbacks)
		"skins":
			_populate_skins(content, session, callbacks)
		_:
			_populate_upgrades(content, session, callbacks)

	var back_cb: Callable = callbacks.get("on_back", Callable()) as Callable
	var back_btn: Button = _make_btn(content, "BACK TO STAGE MAP", Color(0.30, 0.34, 0.44, 1.0), 62.0, 22)
	back_btn.pressed.connect(func() -> void:
		if back_cb.is_valid(): back_cb.call()
	)


static func _add_tab_bar(content: VBoxContainer, active_tab: String, on_tab: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	for entry: Array in TAB_LABELS:
		var tid: String = str(entry[0])
		var active: bool = (tid == active_tab)
		var fill: Color = Color(0.94, 0.56, 0.16, 1.0) if active else Color(0.18, 0.22, 0.32, 1.0)
		var btn: Button = _make_btn(row, str(entry[1]), fill, 52.0, 20)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			if on_tab.is_valid(): on_tab.call(tid)
		)


static func _populate_upgrades(content: VBoxContainer, session: CampaignSession, callbacks: Dictionary) -> void:
	var on_buy: Callable = callbacks.get("on_buy_upgrade", Callable()) as Callable
	var on_ad: Callable = callbacks.get("on_ad_upgrade", Callable()) as Callable
	var colors: Dictionary = {
		"cannon_power": Color(0.98, 0.62, 0.18, 1.0),
		"broth_heat": Color(0.98, 0.34, 0.24, 1.0),
		"turbo_speed": Color(0.28, 0.90, 1.0, 1.0),
	}
	for uid: String in UpgradeCatalog.get_upgrade_ids():
		var info: Dictionary = UpgradeCatalog.get_upgrade_info(uid)
		var lv: int = session.get_upgrade_level(uid)
		var cost: int = UpgradeCatalog.get_next_cost(uid, lv)
		var row: HBoxContainer = _make_row(content)
		var badge: StoreIconBadge = StoreIconBadge.new()
		badge.setup(uid, colors.get(uid, Color.WHITE) as Color)
		row.add_child(badge)

		var col: VBoxContainer = _make_info_col(row)
		_add_label(col, "%s (LV %d/%d)" % [str(info["name"]), lv, UpgradeCatalog.MAX_LEVEL], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		var delta_txt: String = StoreCatalog.format_upgrade_green_delta(uid, lv)
		_add_label(col, "%s  [%s]" % [UpgradeCatalog.format_stat_value(uid, lv), delta_txt], 18, Color(0.18, 0.90, 0.44, 1.0), HORIZONTAL_ALIGNMENT_LEFT)

		var actions: VBoxContainer = _make_actions_col(row)
		var can_buy: bool = session.can_purchase_upgrade(uid)
		var buy_txt: String = "MAXED" if cost < 0 else "BUY (%d)" % cost
		var buy_btn: Button = _make_btn(actions, buy_txt, Color(0.94, 0.56, 0.16, 1.0) if can_buy else Color(0.24, 0.27, 0.34, 0.88), 44.0, 18)
		buy_btn.disabled = not can_buy
		if can_buy:
			var cap_uid: String = uid
			buy_btn.pressed.connect(func() -> void:
				if on_buy.is_valid(): on_buy.call(cap_uid)
			)
		if cost > 0:
			var ad_btn: Button = _make_btn(actions, "▶ WATCH AD: FREE +1", Color(0.20, 0.62, 0.44, 1.0), 40.0, 15)
			var cap_ad_uid: String = uid
			ad_btn.pressed.connect(func() -> void:
				if on_ad.is_valid(): on_ad.call(cap_ad_uid)
			)


static func _populate_boosters(content: VBoxContainer, session: CampaignSession, callbacks: Dictionary) -> void:
	var on_buy: Callable = callbacks.get("on_buy_booster", Callable()) as Callable
	var on_ad: Callable = callbacks.get("on_ad_booster", Callable()) as Callable
	for bid: String in StoreCatalog.get_booster_ids():
		var info: Dictionary = StoreCatalog.get_booster_info(bid)
		var owned: int = session.get_booster_count(bid)
		var cost: int = int(info.get("cost", 60))
		var row: HBoxContainer = _make_row(content)
		var badge: StoreIconBadge = StoreIconBadge.new()
		badge.setup(str(info.get("icon", "reroll")), info.get("color", Color.WHITE) as Color)
		row.add_child(badge)

		var col: VBoxContainer = _make_info_col(row)
		_add_label(col, "%s  (OWNED: x%d)" % [str(info["name"]), owned], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		_add_label(col, str(info["desc"]), 16, Color(0.75, 0.88, 0.96, 0.92), HORIZONTAL_ALIGNMENT_LEFT)

		var actions: VBoxContainer = _make_actions_col(row)
		var can_buy: bool = session.coins >= cost
		var buy_btn: Button = _make_btn(actions, "BUY (%d)" % cost, Color(0.94, 0.56, 0.16, 1.0) if can_buy else Color(0.24, 0.27, 0.34, 0.88), 44.0, 18)
		buy_btn.disabled = not can_buy
		if can_buy:
			var cap_bid: String = bid
			buy_btn.pressed.connect(func() -> void:
				if on_buy.is_valid(): on_buy.call(cap_bid)
			)
		var ad_btn: Button = _make_btn(actions, "▶ WATCH AD: +1 FREE", Color(0.20, 0.62, 0.44, 1.0), 40.0, 15)
		var cap_ad_bid: String = bid
		ad_btn.pressed.connect(func() -> void:
			if on_ad.is_valid(): on_ad.call(cap_ad_bid)
		)


static func _populate_skins(content: VBoxContainer, session: CampaignSession, callbacks: Dictionary) -> void:
	var on_skin: Callable = callbacks.get("on_skin", Callable()) as Callable
	for sid: String in StoreCatalog.get_skin_ids():
		var info: Dictionary = StoreCatalog.get_skin_info(sid)
		var unlocked: bool = session.is_skin_unlocked(sid)
		var equipped: bool = (session.equipped_skin == sid)
		var cost: int = int(info.get("cost", 0))
		var row: HBoxContainer = _make_row(content)
		var badge: StoreIconBadge = StoreIconBadge.new()
		badge.setup("skin", info.get("trail", Color.WHITE) as Color)
		row.add_child(badge)

		var col: VBoxContainer = _make_info_col(row)
		_add_label(col, str(info["name"]), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		_add_label(col, "Unlocked & Ready" if unlocked else "Skin + Custom Bowl Trail", 16, Color(0.18, 0.90, 0.44, 1.0) if unlocked else Color(0.76, 0.82, 0.92, 0.9), HORIZONTAL_ALIGNMENT_LEFT)

		var actions: VBoxContainer = _make_actions_col(row)
		var btn_txt: String = "EQUIPPED" if equipped else ("EQUIP" if unlocked else "BUY (%d)" % cost)
		var can_act: bool = not equipped and (unlocked or session.coins >= cost)
		var fill: Color = Color(0.20, 0.68, 0.42, 1.0) if equipped else (Color(0.24, 0.56, 0.86, 1.0) if unlocked else (Color(0.94, 0.56, 0.16, 1.0) if can_act else Color(0.24, 0.27, 0.34, 0.88)))
		var btn: Button = _make_btn(actions, btn_txt, fill, 50.0, 18)
		btn.disabled = not can_act
		if can_act:
			var cap_sid: String = sid
			btn.pressed.connect(func() -> void:
				if on_skin.is_valid(): on_skin.call(cap_sid)
			)


static func _make_row(parent: VBoxContainer) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


static func _make_info_col(row: HBoxContainer) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	return col


static func _make_actions_col(row: HBoxContainer) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.custom_minimum_size = Vector2(205.0, 0.0)
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	return col


static func _add_label(parent: Control, text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	parent.add_child(lbl)


static func _make_btn(parent: Control, text: String, fill: Color, min_h: float, font_size: int) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0.0, min_h)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(fill, fill.lightened(0.25), 12, 2))
	btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(fill.lightened(0.1), Color.WHITE, 12, 2))
	btn.add_theme_stylebox_override("pressed", FlavorPalette.make_rounded_box(fill.darkened(0.15), Color.WHITE, 12, 2))
	parent.add_child(btn)
	return btn
