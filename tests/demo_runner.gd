extends Node
## Scripted play-through for the App Store preview video (not a test).
##   godot --path . --resolution 886x1920 --write-movie /tmp/demo.avi --fixed-fps 30 -- --demo --lang=ja
## Order: prologue (full), case briefing, mark three clues, report, solved recap.

var main: Node


func _ready() -> void:
	main = get_parent()
	_run.call_deferred()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _mark_in(inv: Node, clip_id: String, lead: float, hold: float) -> void:
	var c: CaseData = GameState.case_data
	var clip := c.clip_by_id(clip_id)
	inv.select(str(clip["camera"]), int(clip["slot"]))
	var a: Dictionary = clip["anomalies"][0]
	inv.player.seek(maxf(float(a["start"]) + 0.6 - lead, 0.0))
	inv.player.play()
	inv._refresh_play_button()
	await _wait(lead)
	inv._on_mark()
	await _wait(hold)


func _run() -> void:
	Settings.tutorial_done = true
	main.go("prologue")
	await _wait(34.0)
	print("DEMO_MARK prologue_end")
	main.go("cases")
	await _wait(0.2)
	main.current.open_case("case01")
	await _wait(3.2)
	print("DEMO_MARK investigation")
	main.go("investigation")
	await _wait(0.4)
	var inv = main.current
	await _mark_in(inv, "01", 1.6, 2.4)
	await _mark_in(inv, "05", 1.8, 2.4)
	await _mark_in(inv, "13", 1.6, 2.4)
	print("DEMO_MARK report")
	main.go("report")
	await _wait(0.9)
	main.current.fill({"what": "left"}, {"what": "white_sneakers"})
	await _wait(0.7)
	main.current.fill({"what": "left", "courier": "third_party"}, {"what": "white_sneakers", "courier": "no_label_box"})
	await _wait(1.0)
	main.current._on_submit()
	await _wait(9.0)
	print("DEMO_MARK end")
	get_tree().quit()
