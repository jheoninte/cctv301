extends ScreenBase
## 幕間: shown after solving the last case of an act (cases 4 and 8).
## 「第一幕　完」 -> the next act's name and its first case -> on to that case,
## or back to the case files when the next act is not in this version yet.

var next_entry: Dictionary = {}
var _parts: Array[Control] = []
var _tween: Tween


func _ready() -> void:
	var act := Store.act_of(GameState.case_id)
	var track := "interlude_act3" if act == 2 and Bgm.has_track("interlude_act3") else "interlude"
	Bgm.play(track, 2.0)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := UiKit.vbox(26)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := UiKit.screen_margin(v, 48)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var info := Store.act_info(act)
	var end := UiKit.story_label(UiText.t("act_end") % str(info.get("label", "")), 56)
	end.name = "ActEnd"
	end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end)
	_parts.append(end)
	var done_name := UiKit.story_label("「%s」" % info.get("name", ""), 30, UiKit.TEXT_DIM)
	done_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(done_name)
	_parts.append(done_name)

	var gap := Control.new()
	gap.custom_minimum_size.y = 60
	v.add_child(gap)

	for e in Store.cases:
		if int(e.get("act", 1)) == act + 1:
			next_entry = e
			break
	var next_info := Store.act_info(act + 1)
	var later := UiKit.vbox(18)
	if not next_info.is_empty():
		var kicker := UiKit.label(UiText.t("next_act"), 22, UiKit.ACCENT, false)
		kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		later.add_child(kicker)
		var nm := UiKit.story_label("%s　%s" % [next_info.get("label", ""), next_info.get("name", "")], 40)
		nm.name = "NextAct"
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		later.add_child(nm)
		if not next_entry.is_empty():
			var t := UiKit.story_label("%s　%s" % [next_entry.get("number", ""), next_entry.get("title", "")], 26, UiKit.TEXT_DIM)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			later.add_child(t)
			var premise := str(next_entry.get("teaser", ""))
			if not premise.is_empty():
				var teaser := UiKit.story_label(premise, 24)
				teaser.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				later.add_child(teaser)
	v.add_child(later)
	_parts.append(later)

	v.add_child(UiKit.spacer())
	var playable := not next_entry.is_empty() and Store.case_installed(next_entry) and Store.case_unlocked(next_entry)
	var foot := UiKit.vbox(14)
	if not playable:
		var note := UiKit.story_label(UiText.t("coming_soon_note"), 24, UiKit.TEXT_DIM)
		note.name = "ComingNote"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		foot.add_child(note)
	var go := UiKit.button(UiText.t("next_case" if playable else "to_cases"), 100)
	go.name = "NextButton"
	ConsoleStyle.primary(go, "next" if playable else "folder")
	go.pressed.connect(func(): _go(playable))
	foot.add_child(go)
	v.add_child(foot)
	_parts.append(foot)

	for p in _parts:
		p.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_interval(0.4)
	_tween.tween_callback(func():
		Sfx.play("thump")
		Haptics.play("title_card"))
	for i in _parts.size():
		_tween.tween_property(_parts[i], "modulate:a", 1.0, 0.9)
		_tween.tween_interval(0.9 if i == 1 else 0.3)
	# Tap anywhere to show everything at once.
	bg.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			skip())


func skip() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	for p in _parts:
		p.modulate.a = 1.0


func _go(playable: bool) -> void:
	Sfx.play("click")
	if playable and GameState.start_case(str(next_entry["path"])):
		navigate.emit("briefing")
	else:
		navigate.emit("cases")
