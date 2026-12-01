class_name ModalAdBuilder
extends RefCounted


static func add_title_menu_actions(
	content: VBoxContainer,
	on_quick_play: Callable,
	on_endless: Callable,
	on_map: Callable,
	on_store: Callable,
	on_mute: Callable,
	muted: bool
) -> void:
	if content == null:
		return
	var start_btn: Button = _make_btn(content, "START EXPRESS", Color("#F06A2E"), 74.0, 26)
	start_btn.pressed.connect(func() -> void: on_quick_play.call())

	var endless_btn: Button = _make_btn(content, "ENDLESS EXPRESS", Color("#7C3AED"), 68.0, 24)
	endless_btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(Color("#7C3AED"), Color(0.28, 0.92, 1.0, 1.0), 14, 3))
	endless_btn.pressed.connect(func() -> void: on_endless.call())

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	var map_btn: Button = _make_btn(row, "STAGE MAP", Color("#1D6F5B"), 62.0, 22)
	map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_btn.pressed.connect(func() -> void: on_map.call())
	var store_btn: Button = _make_btn(row, "STORE & GARAGE", Color("#D97706"), 62.0, 22)
	store_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_btn.pressed.connect(func() -> void: on_store.call())

	var mute_txt: String = "AUDIO: OFF" if muted else "AUDIO: ON"
	var mute_btn: Button = _make_btn(content, mute_txt, Color("#334155"), 56.0, 22)
	mute_btn.pressed.connect(func() -> void: on_mute.call())


static func add_victory_double_button(content: VBoxContainer, earned: int, can_double: bool, on_click: Callable) -> void:
	if content == null or not can_double or earned <= 0:
		return
	var btn: Button = _make_btn(content, "▶ Watch Ad: 2x Coins (+%d)" % earned, Color(0.86, 0.56, 0.14, 1.0), 76.0, 26)
	btn.pressed.connect(func() -> void: on_click.call())


static func add_defeat_revive_buttons(
	content: VBoxContainer,
	session: CampaignSession,
	can_revive: bool,
	on_ad: Callable,
	on_coins: Callable
) -> void:
	if content == null or not can_revive:
		return
	var ad_btn: Button = _make_btn(content, "▶ Watch Ad: Refresh Board", Color(0.20, 0.62, 0.44, 1.0), 70.0, 24)
	ad_btn.pressed.connect(func() -> void: on_ad.call())

	var can_afford: bool = session != null and session.coins >= MonetizationController.REVIVE_COIN_COST
	var coin_col: Color = Color(0.88, 0.52, 0.16, 1.0) if can_afford else Color(0.22, 0.25, 0.32, 0.85)
	var coin_btn: Button = _make_btn(content, "REFRESH (%d COINS)" % MonetizationController.REVIVE_COIN_COST, coin_col, 66.0, 22)
	coin_btn.disabled = not can_afford
	if can_afford:
		coin_btn.pressed.connect(func() -> void: on_coins.call())


static func add_endless_map_button(content: VBoxContainer, session: CampaignSession, on_endless: Callable) -> void:
	if content == null or session == null or not session.is_endless_unlocked():
		return
	var label_txt: String = "ENDLESS TOKYO EXPRESS (BEST: WAVE %d)" % session.endless_best_wave
	var btn: Button = _make_btn(content, label_txt, Color(0.58, 0.24, 0.72, 1.0), 68.0, 22)
	btn.pressed.connect(func() -> void: on_endless.call())


static func _make_btn(parent: Control, text: String, fill: Color, min_h: float, font_size: int) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0.0, min_h)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(fill, fill.lightened(0.25), 14, 2))
	btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(fill.lightened(0.1), Color.WHITE, 14, 2))
	btn.add_theme_stylebox_override("pressed", FlavorPalette.make_rounded_box(fill.darkened(0.15), Color.WHITE, 14, 2))
	parent.add_child(btn)
	return btn
