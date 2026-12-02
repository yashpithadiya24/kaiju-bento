class_name BoosterHudBar
extends HBoxContainer

signal booster_clicked(booster_id: String)
signal booster_ad_clicked(booster_id: String)

var _buttons: Dictionary = {}
var _labels: Dictionary = {}
var _counts: Dictionary = {}


func _ready() -> void:
	name = "BoosterHudBar"
	custom_minimum_size = Vector2(0.0, 52.0)
	add_theme_constant_override("separation", 10)
	ensure_buttons()


func ensure_buttons() -> void:
	if not _buttons.is_empty():
		return
	for bid: String in StoreCatalog.get_booster_ids():
		var info: Dictionary = StoreCatalog.get_booster_info(bid)
		var accent: Color = info.get("color", Color(0.3, 0.6, 0.9, 1.0)) as Color
		var btn: Button = Button.new()
		btn.name = "Booster_%s" % bid
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 48.0)

		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.add_child(row)

		var badge: StoreIconBadge = StoreIconBadge.new()
		badge.setup(str(info.get("icon", "reroll")), accent, 32.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)

		var lbl: Label = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		row.add_child(lbl)

		var cap_id: String = bid
		btn.pressed.connect(func() -> void:
			if int(_counts.get(cap_id, 0)) > 0:
				booster_clicked.emit(cap_id)
			else:
				booster_ad_clicked.emit(cap_id)
		)
		add_child(btn)
		_buttons[bid] = btn
		_labels[bid] = lbl
		_counts[bid] = 0
		_apply_button_visual(bid, 0)


func get_button(booster_id: String) -> Button:
	return _buttons.get(booster_id) as Button


func refresh_counts(session: CampaignSession) -> void:
	ensure_buttons()
	for bid: String in StoreCatalog.get_booster_ids():
		var cnt: int = session.get_booster_count(bid) if session != null else 0
		_counts[bid] = cnt
		_apply_button_visual(bid, cnt)


func _apply_button_visual(bid: String, cnt: int) -> void:
	var btn: Button = _buttons.get(bid) as Button
	var lbl: Label = _labels.get(bid) as Label
	if btn == null or lbl == null:
		return
	var info: Dictionary = StoreCatalog.get_booster_info(bid)
	var short_name: String = str(info.get("short", bid.to_upper()))
	var accent: Color = info.get("color", Color(0.3, 0.6, 0.9, 1.0)) as Color
	btn.disabled = false
	if cnt > 0:
		lbl.text = "%s x%d" % [short_name, cnt]
		var fill: Color = accent.darkened(0.28)
		btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(fill, accent.lightened(0.2), 10, 2))
		btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(fill.lightened(0.12), Color.WHITE, 10, 2))
	else:
		lbl.text = "%s  ▶ AD" % short_name
		var ad_fill: Color = Color(0.76, 0.48, 0.12, 1.0)
		btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(ad_fill, Color(1.0, 0.88, 0.35, 1.0), 10, 2))
		btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(ad_fill.lightened(0.12), Color.WHITE, 10, 2))
