class_name GaragePanelBuilder
extends RefCounted


static func populate(
	content: VBoxContainer,
	session: CampaignSession,
	on_purchase: Callable,
	on_back: Callable
) -> void:
	_add_label(content, "MECH-TRUCK GARAGE", 42, Color(1.0, 0.86, 0.30, 1.0))
	_add_label(content, "COINS: %d" % session.coins, 26, Color(0.45, 0.92, 1.0, 1.0))

	for uid: String in UpgradeCatalog.get_upgrade_ids():
		var info: Dictionary = UpgradeCatalog.get_upgrade_info(uid)
		var lv: int = session.get_upgrade_level(uid)
		var cost: int = UpgradeCatalog.get_next_cost(uid, lv)
		var cur_stat: String = UpgradeCatalog.format_stat_value(uid, lv)
		var stat_line: String = "%s (LV %d/%d) — %s" % [str(info["name"]), lv, UpgradeCatalog.MAX_LEVEL, cur_stat]
		if cost > 0:
			stat_line += " → %s" % UpgradeCatalog.format_stat_value(uid, lv + 1)

		_add_label(content, "%s\n%s" % [stat_line, str(info["desc"])], 21, Color(0.94, 0.96, 0.98, 1.0))

		var btn_txt: String = "MAXED OUT" if cost < 0 else "UPGRADE (%d COINS)" % cost
		var can_buy: bool = session.can_purchase_upgrade(uid)
		var btn_col: Color = Color(0.94, 0.56, 0.16, 1.0) if can_buy else Color(0.24, 0.27, 0.34, 0.88)
		var btn: Button = _add_button(content, btn_txt, btn_col, 62.0, 22)
		btn.disabled = not can_buy
		if can_buy:
			var captured_id: String = uid
			btn.pressed.connect(func() -> void: on_purchase.call(captured_id))

	var back_btn: Button = _add_button(content, "BACK TO STAGE MAP", Color(0.30, 0.34, 0.44, 1.0), 68.0, 24)
	back_btn.pressed.connect(func() -> void: on_back.call())


static func _add_label(parent: VBoxContainer, text: String, font_size: int, color: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	parent.add_child(lbl)


static func _add_button(parent: VBoxContainer, text: String, fill: Color, min_h: float, font_size: int) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0.0, min_h)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(fill, fill.lightened(0.25), 14, 2))
	btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(fill.lightened(0.1), Color.WHITE, 14, 2))
	btn.add_theme_stylebox_override("pressed", FlavorPalette.make_rounded_box(fill.darkened(0.15), Color.WHITE, 14, 2))
	parent.add_child(btn)
	return btn
