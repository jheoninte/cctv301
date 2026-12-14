extends ScreenBase
## Report: per question, tap an answer and back it with the required clues,
## picked from a grid of the evidence photos; then submit.

var _answers := {}  # question id -> option id ("" = none yet)
var _evidence := {}  # question id -> Array of clue ids, one per slot ("" = empty)
var _answer_buttons := {}  # question id -> {option id: Button}
var _slots := {}  # question id -> Array[Button]
var _submit: Button
var _scroll: ScrollContainer
var _question_panels: Dictionary = {}
var _picker: Control
var _picking := ""
var _pending_evidence: Array[String] = []
var _picker_cards: Dictionary = {}
var _picked_buttons: Array[Button] = []
var _pick_count: Label
var _pick_feedback: Label
var _confirm_evidence_button: Button
var _preview: Control
var _preview_player: ClipPlayer
var _preview_focus: Control
var _preview_end := 0.0
var _guide: Label
var _tutorial_slot: Button


func _ready() -> void:
	Bgm.play("report")
	var c := GameState.case_data
	var outer := UiKit.vbox(14)
	add_child(UiKit.screen_margin(outer, 32))
	outer.add_child(UiKit.story_label(UiText.t("report_header"), 40, UiKit.ACCENT))
	_guide = UiKit.label(UiText.t("report_guide"), 22, UiKit.TEXT_DIM)
	_guide.add_theme_stylebox_override("normal", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, Color(0.03, 0.07, 0.08, 0.85), 6, 10))
	outer.add_child(_guide)

	_scroll = UiKit.vertical_scroll()
	var v := UiKit.vbox(18)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(v)
	outer.add_child(_scroll)

	if GameState.found_clues.is_empty():
		v.add_child(UiKit.label(UiText.t("need_evidence"), 26, UiKit.HINT))

	var num := 0
	for q in c.raw.get("report", {}).get("questions", []):
		num += 1
		var qid := str(q.get("id", ""))
		_answers[qid] = ""
		var panel := PanelContainer.new()
		panel.name = "Question_" + qid
		_question_panels[qid] = panel
		panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 16))
		var pv := UiKit.vbox(10)
		panel.add_child(pv)
		pv.add_child(UiKit.label("Q%d" % num, 20, ConsoleStyle.CYAN, false))
		pv.add_child(UiKit.story_label(str(q.get("prompt", "")), 30))

		# Answers: one tap each (a toggle group, not a dropdown).
		var group := ButtonGroup.new()
		_answer_buttons[qid] = {}
		for o in q.get("options", []):
			var oid := str(o.get("id", ""))
			var b := UiKit.button(str(o.get("label", "")), 68)
			b.name = "Answer_%s_%s" % [qid, oid]
			b.toggle_mode = true
			b.button_group = group
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.pressed.connect(func(): choose_answer(qid, oid))
			pv.add_child(b)
			_answer_buttons[qid][oid] = b

		# Supporting clues: photo slots that open the evidence grid.
		var need := Verdict.picks_needed(c, qid)
		pv.add_child(UiKit.label(UiText.t("evidence_label_n") % need, 22, UiKit.TEXT_DIM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var slots: Array[Button] = []
		var empty := []
		for n in need:
			var slot := _slot_button()
			slot.name = "Slot_%s_%d" % [qid, n]
			var idx := n
			slot.pressed.connect(open_picker.bind(qid))
			var holder := Control.new()
			holder.custom_minimum_size.y = slot.custom_minimum_size.y
			holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			holder.add_child(slot)
			var content := _slot_content()
			holder.add_child(content)
			var preview := content.get_node("Details/Preview") as Button
			preview.pressed.connect(func(): _open_preview(str(_evidence[qid][idx])))
			row.add_child(holder)
			slots.append(slot)
			empty.append("")
		if need == 1:
			# Fill the second column without adding a pick to the report.
			var inactive := _slot_button()
			inactive.name = "InactiveEvidenceSlot"
			inactive.disabled = true
			inactive.focus_mode = Control.FOCUS_NONE
			inactive.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inactive.text = UiText.t("no_extra_evidence")
			inactive.add_theme_stylebox_override("disabled", ConsoleStyle.panel(
				Color(ConsoleStyle.EDGE, 0.45), 0.0, Color(0.04, 0.09, 0.1, 0.45), 6, 8))
			inactive.add_theme_color_override("font_disabled_color", Color(ConsoleStyle.TEXT_DIM, 0.7))
			row.add_child(inactive)
		_slots[qid] = slots
		_evidence[qid] = empty
		pv.add_child(row)
		v.add_child(panel)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	var back := ConsoleStyle.action_icon("back", UiText.t("back"), 84)
	back.name = "BackButton"
	back.pressed.connect(func():
		_remember_scroll()
		navigate.emit("investigation"))
	bottom.add_child(back)
	_submit = UiKit.button(UiText.t("submit"))
	ConsoleStyle.primary(_submit, "report")
	_submit.name = "SubmitButton"
	_submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_submit.pressed.connect(_on_submit)
	bottom.add_child(_submit)
	outer.add_child(bottom)

	# Bring back the draft from last time (only evidence the player still holds).
	fill(GameState.report_answers, GameState.report_evidence)
	if not Settings.report_tutorial_done and not GameState.found_clues.is_empty():
		for qid in _slots:
			var empty: int = _evidence[qid].find("")
			if empty != -1:
				_tutorial_slot = _slots[qid][empty]
				_tutorial_slot.name = "TutorialEvidenceSlot"
				_guide.text = L10n.keep_tail(UiText.t("coach_attach"))
				_guide.add_theme_color_override("font_color", UiKit.HINT)
				_style_slot(_tutorial_slot, false)
				break
	_restore_scroll.call_deferred()


func _restore_scroll() -> void:
	await get_tree().process_frame
	var saved := GameState.report_scroll
	var panel: PanelContainer = _question_panels.get(str(saved.get("question", "")))
	_scroll.scroll_vertical = (roundi(panel.position.y) if panel else 0) + int(saved.get("offset", 0))


func _remember_scroll() -> void:
	var top := _scroll.scroll_vertical
	var anchor := ""
	var offset := top
	for qid in _question_panels:
		var panel: PanelContainer = _question_panels[qid]
		var panel_top := roundi(panel.position.y)
		if panel_top > top:
			break
		anchor = qid
		offset = top - panel_top
	var position_in_report := {"question": anchor, "offset": offset}
	if position_in_report != GameState.report_scroll:
		GameState.report_scroll = position_in_report
		GameState.save_progress()


func _process(delta: float) -> void:
	GameState.add_play_time(delta)
	if is_instance_valid(_preview_player) and _preview_player.is_playing() and _preview_player.get_time() >= _preview_end:
		_preview_player.pause()


func _slot_button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 234)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", UiKit.text_px(23))
	return b


# Keep the playback control outside the picker button's input hierarchy.
func _slot_content() -> VBoxContainer:
	var v := UiKit.vbox(4)
	v.name = "Filled"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_top = 8
	v.offset_right = -8
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.name = "Pic"
	pic.custom_minimum_size = Vector2(0, 136)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var details := HBoxContainer.new()
	details.name = "Details"
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 8)
	v.add_child(details)
	var caption := UiKit.vbox(2)
	caption.name = "Caption"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_child(caption)
	var title := UiKit.story_label("", 24, ConsoleStyle.TEXT, false)
	title.name = "Title"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_child(title)
	var where := UiKit.label("", 19, ConsoleStyle.CYAN, false)
	where.name = "Where"
	where.clip_text = true
	where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_child(where)
	var stamp := UiKit.label("", 18, ConsoleStyle.TEXT, false)
	stamp.name = "RecordedTimestamp"
	stamp.clip_text = true
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_child(stamp)
	var preview := ConsoleStyle.action_icon("play", UiText.t("evidence_preview"), 60)
	preview.name = "Preview"
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_child(preview)
	return v


func choose_answer(qid: String, oid: String) -> void:
	_answers[qid] = oid
	UiKit.click(self)
	_refresh()


## Fill a slot (also used by the grid). "" empties it.
func set_evidence(qid: String, n: int, clue_id: String) -> void:
	if not _evidence.has(qid) or n >= _evidence[qid].size():
		return
	if clue_id != "" and not GameState.found_clues.has(clue_id):
		return
	_evidence[qid][n] = clue_id
	_refresh()


func _refresh() -> void:
	var c := GameState.case_data
	for qid in _answers:
		var chosen: String = _answers[qid]
		for oid in _answer_buttons[qid]:
			var b: Button = _answer_buttons[qid][oid]
			b.set_pressed_no_signal(oid == chosen)
			_style_choice(b, oid == chosen)
		var slots: Array = _slots[qid]
		for n in slots.size():
			var b: Button = slots[n]
			var id: String = _evidence[qid][n]
			var holder := b.get_parent() as Control
			var filled := holder.get_node("Filled") as Control
			filled.visible = id != "" and not GameState.found_clues.is_empty()
			if GameState.found_clues.is_empty():
				b.disabled = true
				b.text = UiText.t("no_evidence_yet")
			elif id == "":
				b.text = "＋ " + UiText.t("choose_evidence_short")
			else:
				b.text = ""
				var clue := c.clue(id)
				(filled.get_node("Pic") as TextureRect).texture = GameState.clue_photo(id)
				(filled.get_node("Details/Caption/Title") as Label).text = str(clue.get("title", id))
				var where := filled.get_node("Details/Caption/Where") as Label
				var timestamp := filled.get_node("Details/Caption/RecordedTimestamp") as Label
				var clip := c.clip_by_id(str(clue.get("clip", "")))
				timestamp.visible = not clip.is_empty() and GameState.found_at.has(id)
				if timestamp.visible:
					var cam := str(clip.get("camera", ""))
					var camera := c.camera(cam)
					where.text = str(camera.get("label", ""))
					var slot_time := c.slot_time(int(clip.get("slot", -1)), cam)
					var marked := float(GameState.found_at[id])
					timestamp.text = ClipPlayer.recorded_timestamp(clip, camera, slot_time, str(c.raw.get("date", "")), marked).replace(" ", "\n")
				else:
					where.text = c.clue_where(id)
			var filled_min_height := filled.get_combined_minimum_size().y + 16.0 if filled.visible else 0.0
			holder.custom_minimum_size.y = maxf(b.custom_minimum_size.y, filled_min_height)
			_style_slot(b, id != "")
	var ev := {}
	for qid in _evidence:
		ev[qid] = _evidence[qid].duplicate()
	if _answers != GameState.report_answers or ev != GameState.report_evidence:
		GameState.set_report_draft(_answers.duplicate(), ev)


func _style_choice(b: Button, chosen: bool) -> void:
	var sb := ConsoleStyle.panel(UiKit.ACCENT if chosen else ConsoleStyle.EDGE, 0.35 if chosen else 0.0,
		UiKit.ACCENT.darkened(0.78) if chosen else ConsoleStyle.PANEL_HI, 6, 14)
	if chosen:
		sb.border_width_left = 6
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, sb)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, UiKit.ACCENT if chosen else ConsoleStyle.TEXT)


func _style_slot(b: Button, filled: bool) -> void:
	var guided := b == _tutorial_slot and not filled
	var edge := UiKit.HINT if guided else (UiKit.ACCENT if filled else ConsoleStyle.EDGE)
	var sb := ConsoleStyle.panel(edge, 0.3 if filled or guided else 0.0,
		Color(0.04, 0.09, 0.1, 0.95), 6, 8)
	if guided:
		sb.set_border_width_all(3)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", UiKit.HINT if guided else (ConsoleStyle.TEXT if filled else ConsoleStyle.TEXT_DIM))
	b.add_theme_color_override("font_disabled_color", Color(ConsoleStyle.TEXT_DIM, 0.7))


func is_picker_chosen(qid: String, evidence: bool = false) -> bool:
	if evidence:
		return not (_evidence[qid] as Array).has("")
	return str(_answers.get(qid, "")) != ""


## Also used by the smoke test. Unknown ids are ignored.
func fill(answers: Dictionary, evidence: Dictionary) -> void:
	for qid in answers:
		if _answer_buttons.has(qid) and _answer_buttons[qid].has(str(answers[qid])):
			_answers[qid] = str(answers[qid])
	for qid in evidence:
		if not _evidence.has(qid):
			continue
		var ids := Verdict.picks(evidence[qid])
		var n := 0
		for id in ids:
			if n >= _evidence[qid].size():
				break
			if GameState.found_clues.has(id) and not (_evidence[qid] as Array).slice(0, n).has(id):
				_evidence[qid][n] = id
				n += 1
	_refresh()


func _on_submit() -> void:
	var feedback := _submission_feedback()
	if not feedback.is_empty():
		_show_toast(feedback)
		return
	var ev := {}
	for qid in _evidence:
		ev[qid] = _evidence[qid].duplicate()
	_remember_scroll()
	if GameState.submit_report(_answers.duplicate(), ev).is_empty():
		_show_toast(UiText.t("report_save_failed"))
		return
	navigate.emit("verdict")


func _submission_feedback() -> String:
	var needs_answers := _answers.values().has("")
	var required_clues := 0
	for slots: Array in _evidence.values():
		if slots.has(""):
			required_clues = maxi(required_clues, slots.size())
	if required_clues > 0:
		var found := GameState.found_clues.size()
		if found == 0:
			return UiText.t("need_evidence")
		if found < required_clues:
			return UiText.t("submit_find_more") % (required_clues - found)
		return UiText.t("submit_missing_both" if needs_answers else "submit_missing_evidence")
	if needs_answers:
		return UiText.t("submit_missing_answers")
	return ""


# --- Evidence grid ---------------------------------------------------------

## Opens the photo grid for one slot of a question.
func open_picker(qid: String) -> void:
	if GameState.found_clues.is_empty() or not _evidence.has(qid):
		return
	_dismiss_toast()
	close_picker()
	_picking = qid
	for id: String in _evidence[qid]:
		if not id.is_empty():
			_pending_evidence.append(id)
	var c := GameState.case_data
	var layer := Control.new()
	layer.name = "EvidenceGrid"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(UiKit.modal_backdrop(Color(0, 0, 0, 0.7), close_picker))
	var insets := UiKit.safe_insets()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", int(insets.x) + 40)
	margin.add_theme_constant_override("margin_bottom", int(insets.y) + 40)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(margin)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.35, Color(0.04, 0.1, 0.12, 0.98), 8, 20))
	margin.add_child(panel)
	var box := UiKit.vbox(12)
	panel.add_child(box)
	var guided := is_instance_valid(_tutorial_slot)
	var need: int = _evidence[qid].size()
	var instruction := UiText.t("choose_evidence_count") % need if need > 1 else UiText.t("coach_pick")
	var guide := UiKit.label(instruction, 22, UiKit.HINT if guided else UiKit.TEXT_DIM)
	guide.name = "EvidencePickerGuide"
	box.add_child(guide)
	box.add_child(UiKit.story_label(Verdict.question_prompt(c, qid), 28))
	var answer: Button = _answer_buttons[qid].get(_answers[qid])
	if answer:
		var context := UiKit.label(UiText.t("selected_answer") % answer.text, 22, UiKit.ACCENT)
		context.name = "EvidenceAnswerContext"
		box.add_child(context)
	var scroll := UiKit.vertical_scroll()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	box.add_child(scroll)
	for id in GameState.found_clues:
		grid.add_child(_grid_card(id))
	_add_reuse_action(box, qid, need)
	var pick_status := UiKit.vbox(4)
	box.add_child(pick_status)
	_pick_count = UiKit.label("", 22, UiKit.ACCENT, false)
	_pick_count.name = "EvidencePickCount"
	pick_status.add_child(_pick_count)
	_pick_feedback = UiKit.label("", 20, UiKit.HINT)
	_pick_feedback.name = "EvidencePickFeedback"
	# Reserve two lines so the grid and confirm button stay in place after selection.
	_pick_feedback.custom_minimum_size.y = UiKit.text_px(20) * 2.5
	pick_status.add_child(_pick_feedback)
	var selection := HBoxContainer.new()
	selection.add_theme_constant_override("separation", 12)
	for i in _evidence[qid].size():
		var chip := ConsoleStyle.console_button("", "close", 58)
		var empty_style := chip.get_theme_stylebox("disabled")
		ConsoleStyle.style_button(chip, ConsoleStyle.panel(ConsoleStyle.CYAN, 0.16, Color("#24525e"), 6, 10))
		chip.add_theme_stylebox_override("disabled", empty_style)
		chip.clip_text = true
		chip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.pressed.connect(_remove_pending_photo.bind(i))
		_picked_buttons.append(chip)
		selection.add_child(chip)
	box.add_child(selection)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var confirm := ConsoleStyle.console_button(UiText.t("evidence_confirm"), "check_on", 68)
	confirm.name = "ConfirmEvidence"
	ConsoleStyle.style_button(confirm, ConsoleStyle.panel(ConsoleStyle.CYAN, 0.22, Color("#1c6068"), 6, 10),
		ConsoleStyle.panel(ConsoleStyle.CYAN, 0.32, Color("#174a53"), 6, 10))
	confirm.add_theme_stylebox_override("disabled", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, Color("#10232a"), 6, 10))
	confirm.add_theme_stylebox_override("focus", ConsoleStyle.panel(Color.WHITE, 0.0, Color.TRANSPARENT, 6, 0))
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.pressed.connect(confirm_evidence)
	row.add_child(confirm)
	_confirm_evidence_button = confirm
	var close := ConsoleStyle.action_icon("close", UiText.t("close"))
	close.pressed.connect(close_picker)
	row.add_child(close)
	box.add_child(row)
	_refresh_picker_selection()
	add_child(layer)
	_picker = layer
	layer.modulate.a = 0.0
	create_tween().tween_property(layer, "modulate:a", 1.0, 0.15)


func _add_reuse_action(parent: VBoxContainer, qid: String, need: int) -> void:
	if need != 2:
		return
	var questions := _evidence.keys()
	var prev_index := questions.find(qid) - 1
	if prev_index < 0:
		return
	var photos := Verdict.picks(_evidence[questions[prev_index]])
	if photos.size() != need or photos[0] == photos[1] or photos == _pending_evidence:
		return
	var reuse := ConsoleStyle.console_button(UiText.t("reuse_evidence") % (prev_index + 1), "check_on", 54)
	reuse.name = "ReuseEvidence"
	reuse.pressed.connect(func():
		_dismiss_toast()
		_pending_evidence.assign(photos)
		_refresh_picker_selection())
	parent.add_child(reuse)


func _grid_card(id: String) -> Control:
	var c := GameState.case_data
	var holder := Control.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size.y = 270
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := Button.new()
	card.name = "Pick_" + id
	card.toggle_mode = true
	card.accessibility_name = str(c.clue(id).get("title", id))
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(card)
	var v := UiKit.vbox(6)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_top = 8
	v.offset_right = -8
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = GameState.clue_photo(id)
	pic.custom_minimum_size = Vector2(0, 140)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var caption_margin := MarginContainer.new()
	caption_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_margin.add_theme_constant_override("margin_right", 68)
	v.add_child(caption_margin)
	var caption := UiKit.vbox(6)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_margin.add_child(caption)
	var t := UiKit.story_label(str(c.clue(id).get("title", id)), 24, ConsoleStyle.TEXT, false)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.max_lines_visible = 2
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_child(t)
	var w := UiKit.label(c.clue_where(id), 19, ConsoleStyle.CYAN, false)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_child(w)
	card.add_child(v)
	var check := TextureRect.new()
	check.name = "SelectedMark"
	check.texture = ConsoleStyle.icon("check_on")
	check.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	check.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	check.modulate = UiKit.ACCENT
	check.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	check.offset_left = -54
	check.offset_right = -10
	check.offset_top = 10
	check.offset_bottom = 54
	card.add_child(check)
	card.pressed.connect(func(): pick(id))
	_picker_cards[id] = card
	var inspect := ConsoleStyle.action_icon("search", UiText.t("inspect_evidence"), 60)
	inspect.name = "Inspect_" + id
	holder.add_child(inspect)
	inspect.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	inspect.offset_left = -68
	inspect.offset_top = -68
	inspect.offset_right = -8
	inspect.offset_bottom = -8
	inspect.pressed.connect(_open_preview.bind(id, true))
	return holder


## Keep the selection inside the picker until the player confirms it.
func pick(clue_id: String) -> void:
	if _picking.is_empty() or not _picker_cards.has(clue_id):
		return
	_dismiss_toast()
	if _pending_evidence.has(clue_id):
		_pending_evidence.erase(clue_id)
	elif _pending_evidence.size() < _evidence[_picking].size():
		_pending_evidence.append(clue_id)
	else:
		(_picker_cards[clue_id] as Button).set_pressed_no_signal(false)
		_pick_feedback.text = L10n.keep_tail(UiText.t("evidence_pick_limit"))
		return
	_refresh_picker_selection()


func _refresh_picker_selection() -> void:
	var required: int = _evidence[_picking].size()
	var missing := required - _pending_evidence.size()
	var to_find := required - GameState.found_clues.size()
	_pick_count.text = UiText.t("evidence_pick_count") % [_pending_evidence.size(), required]
	_pick_feedback.text = ""
	if to_find > 0:
		_pick_feedback.text = L10n.keep_tail(UiText.t("evidence_collect_more") % to_find)
	elif missing > 0:
		_pick_feedback.text = L10n.keep_tail(UiText.t("evidence_pick_more") % missing)
	_confirm_evidence_button.disabled = missing > 0
	for i in _picked_buttons.size():
		var chip := _picked_buttons[i]
		chip.disabled = i >= _pending_evidence.size()
		var title := "" if chip.disabled else str(GameState.case_data.clue(_pending_evidence[i]).get("title", ""))
		chip.text = "—" if chip.disabled else title
		chip.tooltip_text = title
		chip.accessibility_name = UiText.t("clear_choice") + " " + title
	for id in _picker_cards:
		var card: Button = _picker_cards[id]
		var selected := _pending_evidence.has(id)
		card.set_pressed_no_signal(selected)
		card.get_node("SelectedMark").visible = selected
		var sb := ConsoleStyle.panel(UiKit.ACCENT if selected else ConsoleStyle.EDGE, 0.28 if selected else 0.0,
			UiKit.ACCENT.darkened(0.8) if selected else ConsoleStyle.PANEL_HI, 6, 8)
		ConsoleStyle.style_button(card, sb)
		card.add_theme_stylebox_override("focus", ConsoleStyle.panel(ConsoleStyle.CYAN, 0.0, Color.TRANSPARENT, 6, 0))


func _remove_pending_photo(index: int) -> void:
	if index < _pending_evidence.size():
		pick(_pending_evidence[index])


func confirm_evidence() -> void:
	if _picking.is_empty():
		return
	var slots: Array = _evidence[_picking]
	if _pending_evidence.size() < slots.size():
		return
	var learned := is_instance_valid(_tutorial_slot)
	if learned:
		_tutorial_slot = null
		_guide.text = L10n.keep_tail(UiText.t("report_guide"))
		_guide.add_theme_color_override("font_color", UiKit.TEXT_DIM)
		Settings.set_report_tutorial_done()
	for i in slots.size():
		slots[i] = _pending_evidence[i]
	close_picker()
	_refresh()
	Sfx.play("card")
	Haptics.play("tick")
	if learned:
		_show_toast(UiText.t("coach_attached"), UiKit.ACCENT)


func close_picker() -> void:
	if is_instance_valid(_picker):
		_dismiss_toast()
		_close_preview()
		remove_child(_picker)
		_picker.queue_free()
	_picker = null
	_picking = ""
	_pick_count = null
	_pick_feedback = null
	_confirm_evidence_button = null
	_pending_evidence.clear()
	_picker_cards.clear()
	_picked_buttons.clear()


func _open_preview(clue_id: String, inspect_photo: bool = false) -> void:
	if clue_id.is_empty() or is_instance_valid(_preview):
		return
	var c := GameState.case_data
	var clue := c.clue(clue_id)
	var clip := c.clip_by_id(str(clue.get("clip", "")))
	if clip.is_empty():
		return
	_dismiss_toast()
	var box := UiKit.vbox(14)
	var header := HBoxContainer.new()
	var title := UiKit.story_label(str(clue.get("title", "")), 28, UiKit.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var close := ConsoleStyle.action_icon("close", UiText.t("close"))
	close.pressed.connect(_close_preview)
	header.add_child(close)
	box.add_child(header)

	var viewer := Control.new()
	viewer.custom_minimum_size.y = 300
	box.add_child(viewer)
	var player := ClipPlayer.new()
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewer.add_child(player)
	var photo: TextureRect
	if inspect_photo:
		photo = TextureRect.new()
		photo.texture = GameState.clue_photo(clue_id)
		photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.name = "EvidenceStill"
		viewer.add_child(photo)
		player.hide()
	_preview_player = player
	var cam := str(clip.get("camera", ""))
	var video := c.video_path(clip)
	player.set_clip(clip, c.camera(cam), c.slot_time(int(clip.get("slot", 0)), cam),
		str(c.raw.get("date", "")), video, c.keyframe_path(cam), video.is_empty())
	var marked := clampf(float(GameState.found_at.get(clue_id, 0.0)), 0.0, player.get_length())
	var start := maxf(0.0, marked - 1.5)
	_preview_end = minf(player.get_length(), maxf(marked + 1.5, start + 3.0))
	var replay := ConsoleStyle.console_button(UiText.t("evidence_preview"), "play", 68)
	replay.name = "PlayEvidenceExcerpt"
	var still: Button
	if inspect_photo:
		still = ConsoleStyle.console_button(UiText.t("show_saved_photo"), "search", 60)
		still.name = "ShowSavedPhoto"
		still.disabled = true
		still.pressed.connect(func():
			player.pause()
			player.hide()
			photo.show()
			still.disabled = true
			replay.grab_focus())
	var play_excerpt := func():
		if inspect_photo:
			photo.hide()
			player.show()
			still.disabled = false
		player.seek(start)
		player.play()
	replay.pressed.connect(play_excerpt)
	box.add_child(replay)
	if inspect_photo:
		box.add_child(still)

	_preview = UiKit.centered_modal(box, _close_preview)
	_preview.name = "EvidencePreview"
	_preview_focus = get_viewport().gui_get_focus_owner()
	add_child(_preview)
	close.grab_focus()
	if not inspect_photo:
		play_excerpt.call()


func _close_preview() -> void:
	if is_instance_valid(_preview_player):
		_preview_player.pause()
	_preview_player = null
	if is_instance_valid(_preview):
		remove_child(_preview)
		_preview.queue_free()
	_preview = null
	if is_instance_valid(_preview_focus) and _preview_focus.is_visible_in_tree():
		_preview_focus.grab_focus()
	_preview_focus = null
