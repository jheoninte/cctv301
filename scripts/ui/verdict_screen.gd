extends ScreenBase


func _ready() -> void:
	var r := GameState.last_verdict
	var result := str(r.get("result", ""))
	var solved := result == "correct"
	Sfx.play("verdict_correct" if solved else "verdict_wrong")
	Haptics.play("correct" if solved else "wrong")
	if solved:
		Bgm.play("solved", 2.5)
	var v := UiKit.vbox(24)
	add_child(UiKit.margin(v, 44))
	v.add_child(UiKit.label(UiText.t("attempts") % GameState.attempts, 24, UiKit.TEXT_DIM))
	v.add_child(UiKit.story_label(str(r.get("title", "")), 56, UiKit.ACCENT if solved else UiKit.HINT))
	var panel := PanelContainer.new()
	panel.add_child(UiKit.story_label(str(r.get("text", "")), 28))
	v.add_child(panel)
	if not solved and not GameState.hint_clips.is_empty():
		v.add_child(UiKit.label(UiText.t("hint_label"), 26, UiKit.HINT))
		for clip_id in r.get("hint_clips", []):
			var clip := GameState.case_data.clip_by_id(str(clip_id))
			var cam := GameState.case_data.camera(str(clip.get("camera", "")))
			var line := "★ %s %s  %s" % [cam.get("label", ""), cam.get("name", ""),
				GameState.case_data.slot_time(int(clip.get("slot", -1)))]
			v.add_child(UiKit.label(line, 26, UiKit.HINT))
	v.add_child(UiKit.spacer())
	var b: Button
	if solved:
		Settings.set_solved(GameState.case_id)
		v.add_child(UiKit.story_label(UiText.t("case_closed"), 30, UiKit.ACCENT))
		b = UiKit.button(UiText.t("to_cases"), 100)
		b.pressed.connect(func(): navigate.emit("cases"))
	else:
		b = UiKit.button(UiText.t("reinvestigate"), 100)
		b.pressed.connect(func(): navigate.emit("investigation"))
	b.name = "NextButton"
	v.add_child(b)
