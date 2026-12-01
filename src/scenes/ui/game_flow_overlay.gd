class_name GameFlowOverlay
extends Control

signal play_requested()
signal quick_play_requested()
signal stage_selected(stage_id: int)
signal retry_requested(stage_id: int)
signal next_stage_requested(stage_id: int)
signal map_requested()
signal garage_requested()
signal upgrade_purchased(upgrade_id: String)
signal mute_toggled()
signal double_coins_requested()
signal revive_ad_requested()
signal revive_coins_requested()
signal endless_requested()

enum ScreenState {
	TITLE = 0,
	STAGE_MAP = 1,
	GAMEPLAY = 2,
	VICTORY = 3,
	DEFEAT = 4,
	GARAGE = 5,
}

var _screen_state: int = ScreenState.GAMEPLAY
var _muted: bool = false
var _dim_bg: ColorRect = null
var _center: CenterContainer = null
var _card: PanelContainer = null
var _content: VBoxContainer = null


func _ready() -> void:
	z_index = 40
	mouse_filter = Control.MOUSE_FILTER_STOP
	ensure_ui()


func ensure_ui() -> void:
	if _dim_bg != null:
		return
	_dim_bg = ColorRect.new()
	_dim_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.05, 0.06, 0.11, 0.78)
	add_child(_dim_bg)

	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(780.0, 0.0)
	var card_style: StyleBoxFlat = FlavorPalette.make_rounded_box(
		Color(0.11, 0.14, 0.22, 0.96),
		Color(0.96, 0.72, 0.24, 1.0),
		20,
		3
	)
	card_style.content_margin_left = 32.0
	card_style.content_margin_right = 32.0
	card_style.content_margin_top = 32.0
	card_style.content_margin_bottom = 32.0
	_card.add_theme_stylebox_override("panel", card_style)
	_center.add_child(_card)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 18)
	_card.add_child(_content)


func get_screen_state() -> int:
	return _screen_state


func set_muted_state(muted: bool) -> void:
	_muted = muted


func show_gameplay() -> void:
	ensure_ui()
	_screen_state = ScreenState.GAMEPLAY
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_title() -> void:
	ensure_ui()
	_clear_content()
	_screen_state = ScreenState.TITLE
	_dim_bg.color = Color(0.06, 0.05, 0.13, 0.88)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	var chef_tex: Texture2D = SpriteRegistry.get_chef_portrait_texture()
	if chef_tex != null:
		var portrait: TextureRect = TextureRect.new()
		portrait.texture = chef_tex
		portrait.custom_minimum_size = Vector2(180.0, 180.0)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_content.add_child(portrait)

	_add_label("KAIJU BENTO", 54, Color(1.0, 0.86, 0.30, 1.0))
	_add_label("MONSTER TRUCKER EXPRESS", 28, Color(0.32, 0.90, 1.0, 1.0))
	_add_label("Clear bento lines to fire steaming ramen mortars\nand calm the chasing Kaiju!", 22, Color(0.90, 0.92, 0.96, 0.92))
	var start_btn: Button = _add_button("START EXPRESS", Color(0.94, 0.42, 0.18, 1.0))
	start_btn.pressed.connect(func() -> void: quick_play_requested.emit())
	var map_btn: Button = _add_button("STAGE MAP", Color(0.22, 0.44, 0.68, 1.0), 60.0, 22)
	map_btn.pressed.connect(func() -> void: play_requested.emit())
	_add_mute_button()


func show_stage_map(session: CampaignSession) -> void:
	ensure_ui()
	_clear_content()
	_screen_state = ScreenState.STAGE_MAP
	_dim_bg.color = Color(0.05, 0.07, 0.12, 0.90)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	_add_label("TOKYO HIGHWAY MAP", 42, Color(1.0, 0.86, 0.30, 1.0))
	_add_label("COINS: %d   |   UNLOCKED: %d / 6" % [session.coins, session.unlocked_stage], 22, Color(0.45, 0.92, 1.0, 1.0))

	for stage: Dictionary in StageCatalog.get_all_stages():
		var sid: int = int(stage["stage_id"])
		var unlocked: bool = session.is_stage_unlocked(sid)
		var stars: int = session.get_stage_stars(sid)
		var star_txt: String = "★".repeat(stars) + "☆".repeat(3 - stars) if stars > 0 else ("READY" if unlocked else "LOCKED")
		var label_txt: String = "STAGE %d: %s — %s  [%s]" % [sid, str(stage["name"]), str(stage["boss_name"]), star_txt]
		var btn_col: Color = Color(0.18, 0.56, 0.44, 1.0) if unlocked else Color(0.20, 0.23, 0.30, 0.85)
		var btn: Button = _add_button(label_txt, btn_col, 66.0, 22)
		btn.disabled = not unlocked
		if unlocked:
			btn.pressed.connect(func() -> void: stage_selected.emit(sid))

	var garage_btn: Button = _add_button("GARAGE UPGRADES", Color(0.92, 0.54, 0.16, 1.0), 68.0, 24)
	garage_btn.pressed.connect(func() -> void: garage_requested.emit())
	ModalAdBuilder.add_endless_map_button(_content, session, func() -> void: endless_requested.emit())
	_add_mute_button()


func show_victory(stage_id: int, summary: Dictionary, can_double: bool = false) -> void:
	ensure_ui()
	_clear_content()
	_screen_state = ScreenState.VICTORY
	_dim_bg.color = Color(0.05, 0.08, 0.12, 0.52)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	var stars: int = int(summary.get("stars", 1))
	var earned: int = int(summary.get("coins_earned", 100))
	var total: int = int(summary.get("total_coins", earned))
	var next_id: int = int(summary.get("next_stage_id", -1))

	_add_label("KAIJU CALMED! ★".replace("★", "★".repeat(stars)), 44, Color(1.0, 0.90, 0.28, 1.0))
	_add_label("STAGE %d CLEAR  •  +%d COINS (TOTAL: %d)" % [stage_id, earned, total], 24, Color(0.95, 0.96, 0.98, 1.0))
	ModalAdBuilder.add_victory_double_button(_content, earned, can_double, func() -> void: double_coins_requested.emit())

	if next_id > 0:
		var next_btn: Button = _add_button("NEXT STAGE (STAGE %d)" % next_id, Color(0.20, 0.68, 0.42, 1.0))
		next_btn.pressed.connect(func() -> void: next_stage_requested.emit(next_id))

	var replay_btn: Button = _add_button("REPLAY STAGE %d" % stage_id, Color(0.24, 0.48, 0.78, 1.0))
	replay_btn.pressed.connect(func() -> void: retry_requested.emit(stage_id))

	var map_btn: Button = _add_button("STAGE MAP", Color(0.30, 0.34, 0.44, 1.0))
	map_btn.pressed.connect(func() -> void: map_requested.emit())

	var garage_btn: Button = _add_button("GARAGE UPGRADES", Color(0.92, 0.54, 0.16, 1.0))
	garage_btn.pressed.connect(func() -> void: garage_requested.emit())


func show_defeat(stage_id: int, run_state: int, can_revive: bool = false, session: CampaignSession = null) -> void:
	ensure_ui()
	_clear_content()
	_screen_state = ScreenState.DEFEAT
	_dim_bg.color = Color(0.14, 0.04, 0.06, 0.68)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	var reason: String = "KAIJU CAUGHT THE TRUCK!" if run_state == StageSimulator.RunState.DEFEAT_CAUGHT else "BENTO BOARD JAMMED!"
	_add_label("STAGE %d FAILED" % stage_id, 44, Color(1.0, 0.36, 0.36, 1.0))
	_add_label(reason, 26, Color(0.96, 0.88, 0.86, 1.0))
	ModalAdBuilder.add_defeat_revive_buttons(_content, session, can_revive, func() -> void: revive_ad_requested.emit(), func() -> void: revive_coins_requested.emit())

	var retry_btn: Button = _add_button("RETRY STAGE %d" % stage_id, Color(0.90, 0.30, 0.26, 1.0))
	retry_btn.pressed.connect(func() -> void: retry_requested.emit(stage_id))

	var map_btn: Button = _add_button("STAGE MAP", Color(0.30, 0.34, 0.44, 1.0))
	map_btn.pressed.connect(func() -> void: map_requested.emit())


func show_garage(session: CampaignSession) -> void:
	ensure_ui()
	_clear_content()
	_screen_state = ScreenState.GARAGE
	_dim_bg.color = Color(0.05, 0.07, 0.12, 0.92)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	GaragePanelBuilder.populate(
		_content,
		session,
		func(id: String) -> void: upgrade_purchased.emit(id),
		func() -> void: map_requested.emit()
	)


func _clear_content() -> void:
	if _content == null:
		return
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.free()


func _add_label(text: String, font_size: int, color: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	_content.add_child(lbl)
	return lbl


func _add_button(text: String, fill: Color, min_h: float = 76.0, font_size: int = 26) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0.0, min_h)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(fill, fill.lightened(0.25), 14, 2))
	btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(fill.lightened(0.1), Color.WHITE, 14, 2))
	btn.add_theme_stylebox_override("pressed", FlavorPalette.make_rounded_box(fill.darkened(0.15), Color.WHITE, 14, 2))
	_content.add_child(btn)
	return btn


func _add_mute_button() -> void:
	var label_txt: String = "AUDIO: OFF" if _muted else "AUDIO: ON"
	var fill: Color = Color(0.28, 0.30, 0.38, 1.0) if _muted else Color(0.20, 0.50, 0.68, 1.0)
	var btn: Button = _add_button(label_txt, fill, 60.0, 22)
	btn.pressed.connect(func() -> void: mute_toggled.emit())
