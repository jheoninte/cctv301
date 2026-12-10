extends ScreenBase
## Report: per question, an answer and two different supporting clues; then submit.

var _answer_pickers := {}  # question id -> OptionButton
var _evidence_pickers := {}  # question id -> Array[OptionButton] (one per supporting clue)
var _submit: Button


func _ready() -> void:
	Bgm.play("report")
	var c := GameState.case_data
	var outer := UiKit.vbox(18)
	add_child(UiKit.screen_margin(outer, 32))
	outer.add_child(UiKit.story_label(UiText.t("report_header"), 40, UiKit.ACCENT))
	outer.add_child(UiKit.label(UiText.t("report_guide"), 22, UiKit.TEXT_DIM))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := UiKit.vbox(18)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	outer.add_child(scroll)

	if GameState.found_clues.is_empty():
		v.add_child(UiKit.label(UiText.t("need_evidence"), 26, UiKit.HINT))

	for q in c.raw.get("report", {}).get("questions", []):
		var qid := str(q.get("id", ""))
		var panel := PanelContainer.new()
		var pv := UiKit.vbox(12)
		panel.add_child(pv)
		pv.add_child(UiKit.story_label(str(q.get("prompt", "")), 30))

		var answer := OptionButton.new()
		_limit_popup(answer)
		answer.custom_minimum_size = Vector2(0, 76)
		answer.add_item(UiText.t("choose_answer"))
		answer.set_item_metadata(0, "")
		for o in q.get("options", []):
			answer.add_item(str(o.get("label", "")))
			answer.set_item_metadata(answer.item_count - 1, str(o.get("id", "")))
		answer.get_popup().set_item_disabled(0, true)  # placeholder: shown in the field, not pickable
		answer.item_selected.connect(func(_i): _refresh())
		pv.add_child(answer)
		_answer_pickers[qid] = answer

		# Supporting clues: two different ones per question (fewer if the case accepts fewer).
		var need := Verdict.picks_needed(c, qid)
		pv.add_child(UiKit.label(UiText.t("evidence_label_n") % need if need > 1 else UiText.t("evidence_label"), 22, UiKit.TEXT_DIM))
		var list: Array[OptionButton] = []
		for n in need:
			var ev := _evidence_picker(c)
			ev.name = "Evidence_%s_%d" % [qid, n]
			pv.add_child(ev)
			list.append(ev)
		_evidence_pickers[qid] = list
		v.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var back := UiKit.button(UiText.t("back"))
	back.custom_minimum_size.x = 180
	back.pressed.connect(func(): navigate.emit("investigation"))
	row.add_child(back)
	_submit = UiKit.button(UiText.t("submit"))
	ConsoleStyle.primary(_submit, "report")
	_submit.name = "SubmitButton"
	_submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_submit.pressed.connect(_on_submit)
	row.add_child(_submit)
	outer.add_child(row)
	# Bring back the draft from last time (only evidence the player still holds).
	for qid in GameState.report_answers:
		if _answer_pickers.has(qid):
			_select_by_meta(_answer_pickers[qid], str(GameState.report_answers[qid]))
	for qid in GameState.report_evidence:
		if _evidence_pickers.has(qid):
			var saved := Verdict.picks(GameState.report_evidence[qid])
			for n in mini(saved.size(), _evidence_pickers[qid].size()):
				_select_by_meta(_evidence_pickers[qid][n], saved[n])
	_refresh()


func _evidence_picker(c: CaseData) -> OptionButton:
	var ev := OptionButton.new()
	_limit_popup(ev)
	ev.custom_minimum_size = Vector2(0, 76)
	ev.add_item(UiText.t("choose_evidence"))
	ev.set_item_metadata(0, "")
	if GameState.found_clues.is_empty():
		# Nothing to pick yet: say so in the field instead of opening an empty list.
		ev.set_item_text(0, UiText.t("no_evidence_yet"))
		ev.disabled = true
		ev.add_theme_icon_override("arrow", ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8)))
	for clue_id in GameState.found_clues:
		# "Title  (CAM-01 22:10)" so similar clues are easy to tell apart.
		ev.add_item(UiText.t("evidence_where") % [str(c.clue(clue_id).get("title", clue_id)), c.clue_where(clue_id)])
		ev.set_item_metadata(ev.item_count - 1, clue_id)
	if not GameState.found_clues.is_empty():
		ev.get_popup().set_item_disabled(0, true)
	ev.item_selected.connect(func(_i): _refresh())
	return ev


## The clues picked for one question ("" for an empty picker).
func _picked(qid: String) -> Array:
	var out := []
	for ev in _evidence_pickers[qid]:
		out.append(_selected(ev))
	return out


func _selected(picker: OptionButton) -> String:
	return str(picker.get_item_metadata(picker.selected)) if picker.selected >= 0 else ""


func _refresh() -> void:
	var ready := true
	for qid in _answer_pickers:
		_style_picker(_answer_pickers[qid])
		if _selected(_answer_pickers[qid]) == "":
			ready = false
		# A clue already used for this question is greyed out in its other picker.
		var picked := _picked(qid)
		var pickers: Array = _evidence_pickers[qid]
		for n in pickers.size():
			var ev: OptionButton = pickers[n]
			_style_picker(ev)
			if picked[n] == "":
				ready = false
			for i in range(1, ev.item_count):
				var id := str(ev.get_item_metadata(i))
				var used := false
				for m in pickers.size():
					if m != n and picked[m] == id:
						used = true
				ev.get_popup().set_item_disabled(i, used)
	_submit.disabled = not ready
	var answers := {}
	var evidence := {}
	for qid in _answer_pickers:
		answers[qid] = _selected(_answer_pickers[qid])
		evidence[qid] = _picked(qid)
	if answers != GameState.report_answers or evidence != GameState.report_evidence:
		GameState.set_report_draft(answers, evidence)


## Placeholder ("…を選択") stays dim; a chosen answer is shown in the accent
## colour with an accent bar on the left so filled fields stand out.
func _style_picker(picker: OptionButton) -> void:
	var chosen := _selected(picker) != ""
	var color := UiKit.ACCENT if chosen else UiKit.TEXT_DIM
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		picker.add_theme_color_override(state, color)
	var sb := UiKit.box(UiKit.ACCENT.darkened(0.78) if chosen else UiKit.PANEL_LIGHT, 10, 14)
	if chosen:
		sb.border_width_left = 6
		sb.border_color = UiKit.ACCENT
	for state in ["normal", "hover", "pressed", "disabled"]:
		picker.add_theme_stylebox_override(state, sb)
	picker.add_theme_color_override("font_disabled_color", Color(UiKit.TEXT_DIM, 0.8))


func is_picker_chosen(qid: String, evidence: bool = false) -> bool:
	if evidence:
		return not _picked(qid).has("")
	return _selected(_answer_pickers[qid]) != ""


## Also used by the smoke test.
func fill(answers: Dictionary, evidence: Dictionary) -> void:
	for qid in answers:
		_select_by_meta(_answer_pickers[qid], answers[qid])
	for qid in evidence:
		var ids := Verdict.picks(evidence[qid])
		for n in mini(ids.size(), _evidence_pickers[qid].size()):
			_select_by_meta(_evidence_pickers[qid][n], ids[n])
	_refresh()


func _select_by_meta(picker: OptionButton, value: String) -> void:
	for i in picker.item_count:
		if str(picker.get_item_metadata(i)) == value:
			picker.select(i)
			return


func _on_submit() -> void:
	var answers := {}
	var evidence := {}
	for qid in _answer_pickers:
		answers[qid] = _selected(_answer_pickers[qid])
		evidence[qid] = _picked(qid)
	GameState.submit_report(answers, evidence)
	navigate.emit("verdict")


## Long lists (evidence) scroll inside the safe area instead of running
## under the home indicator.
func _limit_popup(picker: OptionButton) -> void:
	var vh := get_viewport_rect().size.y if is_inside_tree() else 1560.0
	var insets := UiKit.safe_insets()
	picker.get_popup().max_size = Vector2i(16384, int((vh - insets.x - insets.y) * 0.55))  # x must be non-zero or the limit is ignored
