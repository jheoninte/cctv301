extends ScreenBase
## Report: per question, tap an answer and back it with two different clues,
## picked from a grid of the evidence photos; then submit.

var _answers := {}  # question id -> option id ("" = none yet)
var _evidence := {}  # question id -> Array of clue ids, one per slot ("" = empty)
var _answer_buttons := {}  # question id -> {option id: Button}
var _slots := {}  # question id -> Array[Button]
var _submit: Button
var _picker: Control
var _picking := ["", 0]  # question id, slot being filled


func _ready() -> void:
	Bgm.play("report")
	var c := GameState.case_data
	var outer := UiKit.vbox(14)
	add_child(UiKit.screen_margin(outer, 32))
	outer.add_child(UiKit.story_label(UiText.t("report_header"), 40, UiKit.ACCENT))
	var guide := UiKit.label(UiText.t("report_guide"), 22, UiKit.TEXT_DIM)
	guide.add_theme_stylebox_override("normal", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, Color(0.03, 0.07, 0.08, 0.85), 6, 10))
	outer.add_child(guide)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := UiKit.vbox(18)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	outer.add_child(scroll)

	if GameState.found_clues.is_empty():
		v.add_child(UiKit.label(UiText.t("need_evidence"), 26, UiKit.HINT))

	var num := 0
	for q in c.raw.get("report", {}).get("questions", []):
		num += 1
		var qid := str(q.get("id", ""))
		_answers[qid] = ""
		var panel := PanelContainer.new()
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
		pv.add_child(UiKit.label(UiText.t("evidence_label_n") % need if need > 1 else UiText.t("evidence_label"), 22, UiKit.TEXT_DIM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var slots: Array[Button] = []
		var empty := []
		for n in need:
			var slot := _slot_button()
			slot.name = "Slot_%s_%d" % [qid, n]
			var idx := n
			slot.pressed.connect(func(): open_picker(qid, idx))
			row.add_child(slot)
			slots.append(slot)
			empty.append("")
		_slots[qid] = slots
		_evidence[qid] = empty
		pv.add_child(row)
		v.add_child(panel)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	var back := UiKit.button(UiText.t("back"))
	back.custom_minimum_size.x = 180
	back.pressed.connect(func(): navigate.emit("investigation"))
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


func _process(delta: float) -> void:
	GameState.add_play_time(delta)


func _slot_button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 210)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", UiKit.text_px(23))
	# A filled slot shows the photo, then the clue's name (up to two lines) and where.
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
	pic.custom_minimum_size = Vector2(0, 92)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var title := UiKit.story_label("", 24, ConsoleStyle.TEXT, false)
	title.name = "Title"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title)
	var where := UiKit.label("", 19, ConsoleStyle.CYAN, false)
	where.name = "Where"
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	where.clip_text = true
	where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(where)
	b.add_child(v)
	# × on a photo the last verdict said does not back this answer (from the 2nd report on).
	var bad := UiKit.label("×", 72, UiKit.ALERT, false)
	bad.name = "Bad"
	bad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bad.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	bad.offset_right = -10
	bad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bad.visible = false
	b.add_child(bad)
	return b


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
	var ready := true
	for qid in _answers:
		var chosen: String = _answers[qid]
		if chosen == "":
			ready = false
		for oid in _answer_buttons[qid]:
			var b: Button = _answer_buttons[qid][oid]
			b.set_pressed_no_signal(oid == chosen)
			_style_choice(b, oid == chosen)
		var slots: Array = _slots[qid]
		for n in slots.size():
			var b: Button = slots[n]
			var id: String = _evidence[qid][n]
			if id == "":
				ready = false
			var filled: Control = b.get_node("Filled")
			(b.get_node("Bad") as Label).visible = id != "" and is_bad_pick(qid, id)
			filled.visible = id != "" and not GameState.found_clues.is_empty()
			if GameState.found_clues.is_empty():
				b.disabled = true
				b.text = UiText.t("no_evidence_yet")
			elif id == "":
				b.text = "＋ " + UiText.t("choose_evidence_short")
			else:
				b.text = ""
				(filled.get_node("Pic") as TextureRect).texture = GameState.clue_photo(id)
				(filled.get_node("Title") as Label).text = str(c.clue(id).get("title", id))
				(filled.get_node("Where") as Label).text = c.clue_where(id)
			_style_slot(b, id != "")
	_submit.disabled = not ready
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
	var sb := ConsoleStyle.panel(UiKit.ACCENT if filled else ConsoleStyle.EDGE, 0.3 if filled else 0.0,
		Color(0.04, 0.09, 0.1, 0.95), 6, 8)
	if not filled:
		sb.border_color = Color(ConsoleStyle.EDGE, 0.9)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", ConsoleStyle.TEXT if filled else ConsoleStyle.TEXT_DIM)
	b.add_theme_color_override("font_disabled_color", Color(ConsoleStyle.TEXT_DIM, 0.7))


## The last verdict (2nd partly right report or later) said this clue does not back qid.
func is_bad_pick(qid: String, clue_id: String) -> bool:
	if GameState.last_verdict.is_empty() or GameState.verdict_stage() < 2:
		return false
	return (GameState.last_verdict.get("bad_picks", {}).get(qid, []) as Array).has(clue_id)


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
	var ev := {}
	for qid in _evidence:
		ev[qid] = _evidence[qid].duplicate()
	GameState.submit_report(_answers.duplicate(), ev)
	navigate.emit("verdict")


# --- Evidence grid ---------------------------------------------------------

## Opens the photo grid for one slot of a question.
func open_picker(qid: String, n: int) -> void:
	if GameState.found_clues.is_empty():
		return
	close_picker()
	_picking = [qid, n]
	var c := GameState.case_data
	var layer := Control.new()
	layer.name = "EvidenceGrid"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close_picker())
	layer.add_child(dim)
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
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.35, Color(0.04, 0.1, 0.12, 0.98), 8, 20))
	margin.add_child(panel)
	var box := UiKit.vbox(12)
	panel.add_child(box)
	box.add_child(UiKit.label(UiText.t("choose_evidence"), 22, UiKit.TEXT_DIM))
	box.add_child(UiKit.story_label(Verdict.question_prompt(c, qid), 28))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	box.add_child(scroll)
	var current: String = _evidence[qid][n]
	for id in GameState.found_clues:
		var used := false
		for m in _evidence[qid].size():
			if m != n and _evidence[qid][m] == id:
				used = true  # already backs this question in the other slot
		grid.add_child(_grid_card(id, id == current, used))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if current != "":
		var clear := UiKit.button(UiText.t("clear_choice"), 64)
		clear.name = "ClearChoice"
		clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clear.pressed.connect(func(): pick(""))
		row.add_child(clear)
	var close := UiKit.button(UiText.t("close"), 64)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(close_picker)
	row.add_child(close)
	box.add_child(row)
	add_child(layer)
	_picker = layer
	layer.modulate.a = 0.0
	create_tween().tween_property(layer, "modulate:a", 1.0, 0.15)


func _grid_card(id: String, current: bool, used: bool) -> Control:
	var c := GameState.case_data
	var card := Button.new()
	card.name = "Pick_" + id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 270
	var edge := UiKit.ACCENT if current else ConsoleStyle.EDGE
	var sb := ConsoleStyle.panel(edge, 0.4 if current else 0.0, ConsoleStyle.PANEL_HI if not current else UiKit.ACCENT.darkened(0.8), 6, 8)
	var hover := ConsoleStyle.panel(ConsoleStyle.CYAN, 0.35, ConsoleStyle.PANEL_HI, 6, 8)
	for state in ["normal", "focus", "disabled"]:
		card.add_theme_stylebox_override(state, sb)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", hover)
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
	var t := UiKit.story_label(str(c.clue(id).get("title", id)), 24, UiKit.ACCENT if current else ConsoleStyle.TEXT, false)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.max_lines_visible = 2
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var w := UiKit.label(c.clue_where(id), 19, ConsoleStyle.CYAN, false)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(w)
	card.add_child(v)
	if used:
		# Already in the other slot: tapping it swaps the two slots.
		pic.modulate = Color(1, 1, 1, 0.45)
		var tag := UiKit.label("⇄ " + UiText.t("swap_slot"), 17, UiKit.HINT, false)
		tag.name = "SwapTag"
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tag)
	card.pressed.connect(func(): pick(id))
	return card


## Choose a clue for the slot the grid was opened for ("" clears it).
func pick(clue_id: String) -> void:
	var qid := str(_picking[0])
	var n := int(_picking[1])
	if clue_id != "" and _evidence.has(qid):
		# Picked from the other slot: the two slots trade places.
		var slots: Array = _evidence[qid]
		var other := slots.find(clue_id)
		if other >= 0 and other != n:
			slots[other] = slots[n]
	set_evidence(qid, n, clue_id)
	Sfx.play("card")
	Haptics.play("tick")
	close_picker()


func close_picker() -> void:
	if is_instance_valid(_picker):
		remove_child(_picker)
		_picker.queue_free()
	_picker = null
