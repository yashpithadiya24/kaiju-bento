class_name BoosterHudBar
extends HBoxContainer

signal booster_clicked(booster_id: String)

var _buttons: Dictionary = {}


func _ready() -> void:
	name = "BoosterHudBar"
	custom_minimum_size = Vector2(0.0, 48.0)
	add_theme_constant_override("separation", 12)
	ensure_buttons()


func ensure_buttons() -> void:
	if not _buttons.is_empty():
		return
	for bid: String in StoreCatalog.get_booster_ids():
		var info: Dictionary = StoreCatalog.get_booster_info(bid)
		var fill: Color = (info.get("color", Color(0.3, 0.6, 0.9, 1.0)) as Color).darkened(0.25)
		var btn: Button = Button.new()
		btn.name = "Booster_%s" % bid
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 46.0)
		btn.text = "%s x0" % str(info.get("short", bid.to_upper()))
		btn.add_theme_font_size_override("font_size", 18)
		btn.add_theme_stylebox_override("normal", FlavorPalette.make_rounded_box(fill, fill.lightened(0.35), 10, 2))
		btn.add_theme_stylebox_override("hover", FlavorPalette.make_rounded_box(fill.lightened(0.12), Color.WHITE, 10, 2))
		btn.add_theme_stylebox_override("disabled", FlavorPalette.make_rounded_box(Color(0.16, 0.19, 0.26, 0.72), Color(0.28, 0.32, 0.42, 0.6), 10, 1))
		var cap_id: String = bid
		btn.pressed.connect(func() -> void: booster_clicked.emit(cap_id))
		add_child(btn)
		_buttons[bid] = btn


func refresh_counts(session: CampaignSession) -> void:
	ensure_buttons()
	for bid: String in StoreCatalog.get_booster_ids():
		var btn: Button = _buttons.get(bid) as Button
		if btn == null:
			continue
		var info: Dictionary = StoreCatalog.get_booster_info(bid)
		var cnt: int = session.get_booster_count(bid) if session != null else 0
		btn.text = "%s x%d" % [str(info.get("short", bid.to_upper())), cnt]
		btn.disabled = cnt <= 0
