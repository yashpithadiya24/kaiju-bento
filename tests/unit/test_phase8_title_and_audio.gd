class_name TestPhase8TitleAndAudio
extends RefCounted


static func run(t: RefCounted) -> void:
	print("[Suite] Sub-Phase 8.4 — Title Endless Mode, Store Button & Menu Audio")

	var overlay: GameFlowOverlay = GameFlowOverlay.new()
	overlay.show_title()
	var labels: Array[String] = []
	for child: Node in overlay.find_children("*", "Button", true, false):
		labels.append((child as Button).text)

	t.assert_true(labels.has("START EXPRESS"), "Title Screen has START EXPRESS button")
	t.assert_true(labels.has("ENDLESS EXPRESS"), "Title Screen exposes ENDLESS EXPRESS directly")
	t.assert_true(labels.has("STAGE MAP"), "Title Screen has STAGE MAP button")
	t.assert_true(labels.has("STORE & GARAGE"), "Title Screen has STORE & GARAGE button")

	var endless_fired: Array[bool] = []
	overlay.endless_requested.connect(func() -> void: endless_fired.append(true))
	for child: Node in overlay.find_children("*", "Button", true, false):
		var btn: Button = child as Button
		if btn.text == "ENDLESS EXPRESS":
			btn.pressed.emit()
	t.assert_true(endless_fired.size() == 1, "Clicking ENDLESS EXPRESS on Title emits endless_requested")
	overlay.free()

	var yml: String = FileAccess.get_file_as_string("res://.github/workflows/web-portals-build.yml")
	t.assert_true(yml.contains("phase-8*"), "Web Portals CI triggers on phase-8* tags")
