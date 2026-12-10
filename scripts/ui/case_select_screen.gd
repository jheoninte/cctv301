extends ScreenBase
## Case list ("事件ファイル"): pick a case (they open in order), buy
## 広告なし＋ヒント無制限, restore purchases.

var _list: VBoxContainer
var _status: Label


func _ready() -> void:
	Bgm.play("title")
	var v := UiKit.vbox(18)
	add_child(UiKit.screen_margin(v, 36))
	var top := HBoxContainer.new()
	var back := UiKit.button(UiText.t("back"), 64)
	back.name = "BackButton"
	back.custom_minimum_size.x = 140
	back.pressed.connect(func(): navigate.emit("title"))
	top.add_child(back)
	var h := UiKit.story_label(UiText.t("cases_header"), 40, UiKit.ACCENT)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(h)
	var opts := UiKit.button(UiText.t("options"), 64)
	opts.name = "OptionsButton"
	opts.custom_minimum_size.x = 140
	opts.add_theme_font_size_override("font_size", 20)
	opts.pressed.connect(func():
		load("res://scripts/ui/options_screen.gd").return_to = "cases"
		navigate.emit("options"))
	top.add_child(opts)
	v.add_child(top)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = UiKit.vbox(14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	v.add_child(scroll)

	_status = UiKit.label("", 24, UiKit.HINT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)

	Store.products_changed.connect(_rebuild)
	Store.purchase_finished.connect(_on_purchase_finished)
	_rebuild()


func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var act := 0
	for entry in Store.cases:
		var a := int(entry.get("act", 1))
		if a != act and not Store.acts.is_empty():
			act = a
			_list.add_child(_act_header(a))
		_list.add_child(_case_button(entry))
	if not Store.no_ads():
		_list.add_child(_no_ads_card())
	if Store.has_store():
		var r := UiKit.button(UiText.t("restore"), 64)
		r.name = "RestoreButton"
		r.add_theme_color_override("font_color", UiKit.TEXT_DIM)
		r.pressed.connect(Store.restore)
		_list.add_child(r)


func _case_button(entry: Dictionary) -> Control:
	var id := str(entry.get("id", ""))
	var installed := Store.case_installed(entry)
	var unlocked := Store.case_unlocked(entry)
	var state: String
	if not installed:
		state = UiText.t("case_coming")
	elif not unlocked:
		state = UiText.t("case_locked")
	elif Settings.solved.has(id):
		state = UiText.t("case_solved")
		if Settings.ranks.has(id):
			state += "　" + UiText.t("rank") % Settings.ranks[id]
	else:
		state = UiText.t("case_new")
	if unlocked and installed:
		# Saved progress: how far along the board is (「捜査中　証拠 4/11」).
		var found := GameState.saved_found_count(id)
		if found >= 0:
			var line := UiText.t("evidence_count") % found
			state = (state + "　" + line) if Settings.solved.has(id) else (UiText.t("case_in_progress") + "　" + line)
	# Card: keyframe thumbnail + number/title, state, and a one-line synopsis
	# (the briefing's key line), shown for locked cases too.
	# A PanelContainer sizes itself to the text; a flat Button on top takes taps.
	var card := PanelContainer.new()
	card.name = "Card_" + id
	card.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 12))
	var b := Button.new()
	b.name = "Case_" + id
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	var hover := ConsoleStyle.panel(ConsoleStyle.CYAN, 0.35, Color(0, 0, 0, 0), 6, 0)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var data := CaseData.load_from_file(str(entry.get("path", ""))) if installed else null
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(176, 99)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if data and not data.cameras.is_empty():
		var kf := data.keyframe_path(str(data.cameras[0].get("id", "")))
		if kf != "":
			pic.texture = load(kf)
	if not unlocked:
		pic.modulate = Color(0.55, 0.6, 0.62)
	if data == null:
		# Not in this version yet: a dark monitor instead of a frame.
		var dark := ColorRect.new()
		dark.color = Color(0, 0, 0, 0.45)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.add_child(dark)
		var ns := UiKit.label("NO SIGNAL", 16, Color(UiKit.TEXT_DIM, 0.7), false)
		if UiKit.mono_font():
			ns.add_theme_font_override("font", UiKit.mono_font())
		ns.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ns.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ns.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ns.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(ns)
	row.add_child(pic)
	var text := UiKit.vbox(4)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var solved := Settings.solved.has(id)
	var title := UiKit.story_label("%s  %s" % [entry.get("number", ""), entry.get("title", "")], 28,
		UiKit.ACCENT if solved else ConsoleStyle.TEXT)
	text.add_child(title)
	var st := UiKit.label(state, 20, UiKit.HINT if not unlocked else UiKit.TEXT_DIM, false)
	st.name = "State"
	text.add_child(st)
	if data:
		var brief: Array = data.raw.get("briefing", [])
		if brief.size() > 1:
			text.add_child(UiKit.story_label(str(brief[1]), 19, UiKit.TEXT_DIM))
	elif entry.has("teaser"):
		# Not in this version yet: the one-line teaser stands in for the synopsis.
		text.add_child(UiKit.story_label(str(entry["teaser"]), 19, UiKit.TEXT_DIM))
	for c in text.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	card.add_child(row)
	card.add_child(b)
	# Locked cases stay tappable (dimmed) and say how to open them.
	b.disabled = not installed
	if not unlocked:
		card.modulate = Color(1, 1, 1, 0.75)
		b.modulate = card.modulate
	b.pressed.connect(func():
		UiKit.click(b)
		open_case(id))
	return card


## Act divider: 「第二幕　見えない住人　　解決 1/4」.
func _act_header(act: int) -> Control:
	var info := Store.act_info(act)
	var total := 0
	var solved := 0
	for e in Store.cases:
		if int(e.get("act", 1)) == act:
			total += 1
			if Settings.solved.has(str(e.get("id", ""))):
				solved += 1
	var row := HBoxContainer.new()
	row.name = "Act_%d" % act
	row.add_theme_constant_override("separation", 14)
	var label := UiKit.story_label("%s　%s" % [info.get("label", ""), info.get("name", "")], 26,
		UiKit.ACCENT if solved == total else ConsoleStyle.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var count := UiKit.label("%d／%d" % [solved, total], 20, UiKit.TEXT_DIM, false)
	count.name = "ActCount"
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(count)
	var pad := Control.new()
	pad.custom_minimum_size.x = 14  # clear of the scroll bar
	row.add_child(pad)
	var box := UiKit.vbox(6)
	if act > 1:
		var gap := Control.new()
		gap.custom_minimum_size.y = 10
		box.add_child(gap)
	box.add_child(row)
	var rule := ColorRect.new()
	rule.color = Color(ConsoleStyle.CYAN, 0.35)
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)
	return box


func _no_ads_card() -> Control:
	var panel := PanelContainer.new()
	panel.name = "NoAdsCard"
	var v := UiKit.vbox(10)
	panel.add_child(UiKit.margin(v, 18))
	var p := Store.product(Store.NO_ADS)
	v.add_child(UiKit.story_label(str(p.get("title", "")), 30, UiKit.HINT))
	v.add_child(UiKit.label(UiText.t("no_ads_desc"), 24, UiKit.TEXT_DIM))
	var b := UiKit.button(UiText.t("buy_pack") % [p.get("title", ""), Store.price(Store.NO_ADS)], 84)
	b.name = "Buy_" + Store.NO_ADS
	b.pressed.connect(func(): buy(Store.NO_ADS))
	v.add_child(b)
	return panel


func buy(product: String) -> void:
	_status.text = ""
	Analytics.log_event("purchase_start", {"product": product})
	if Store.has_store():
		Store.buy(product)
	elif OS.is_debug_build():
		Store.debug_unlock(product)
	else:
		_status.text = UiText.t("store_unavailable")


func _clue_total(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return (d.get("clues", []) as Array).size() if d is Dictionary else 0


func open_case(id: String) -> void:
	for entry in Store.cases:
		if str(entry.get("id", "")) == id:
			if Store.case_unlocked(entry) and Store.case_installed(entry):
				if Settings.solved.has(id):
					_solved_choice(entry)
				elif GameState.start_case(str(entry["path"])):
					navigate.emit("briefing")
			elif not Store.case_unlocked(entry):
				_locked_tap(id)
			return


func _on_purchase_finished(_product: String, ok: bool, _message: String) -> void:
	_status.text = UiText.t("purchase_done" if ok else "purchase_failed")


## A solved case: look back at the ending, or investigate again
## (continue a replay in progress, or start it over).
var _choice: Control


func _solved_choice(entry: Dictionary) -> void:
	close_choice()
	var id := str(entry.get("id", ""))
	var path := str(entry.get("path", ""))
	var box := UiKit.vbox(16)
	box.add_child(UiKit.story_label("%s  %s" % [entry.get("number", ""), entry.get("title", "")], 30, UiKit.ACCENT))
	var rank := str(Settings.ranks.get(id, ""))
	box.add_child(UiKit.label(UiText.t("case_solved") + ("　" + UiText.t("rank") % rank if rank != "" else ""), 22, UiKit.TEXT_DIM))
	var record := UiKit.button(UiText.t("view_record"), 80)
	record.name = "ViewRecord"
	ConsoleStyle.primary(record, "report")
	record.pressed.connect(func():
		close_choice()
		if GameState.start_case(path):
			GameState.open_record()
			navigate.emit("verdict"))
	box.add_child(record)
	var has_replay := GameState.saved_found_count(id) >= 0
	if has_replay:
		var cont := UiKit.button(UiText.t("continue_replay"), 72)
		cont.name = "ContinueReplay"
		cont.pressed.connect(func():
			close_choice()
			if GameState.start_case(path):
				navigate.emit("investigation"))
		box.add_child(cont)
	var again := UiKit.button(UiText.t("restart_case" if has_replay else "replay_case"), 72)
	again.name = "ReplayCase"
	again.pressed.connect(func():
		close_choice()
		GameState.clear_progress(id)
		if GameState.start_case(path):
			navigate.emit("briefing"))
	box.add_child(again)
	box.add_child(UiKit.label(UiText.t("replay_note"), 20, UiKit.TEXT_DIM))
	var close := UiKit.button(UiText.t("close"), 64)
	close.pressed.connect(close_choice)
	box.add_child(close)
	var layer := Control.new()
	layer.name = "SolvedChoice"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 600
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.35, Color(0.04, 0.1, 0.12, 0.97), 8, 28))
	panel.add_child(box)
	center.add_child(panel)
	add_child(layer)
	_choice = layer


func close_choice() -> void:
	if is_instance_valid(_choice):
		_choice.queue_free()
	_choice = null


## Tapped a locked case: cases open in order, so point at the one to solve.
func _locked_tap(id: String) -> void:
	Sfx.play("click")
	Haptics.play("tick")
	_status.text = UiText.t("locked_tap")
	var prev: Control = null
	for e in Store.cases:
		if str(e.get("id", "")) == id:
			break
		prev = _list.find_child("Card_" + str(e.get("id", "")), true, false) as Control
	if prev == null:
		return
	prev.pivot_offset = prev.size / 2.0
	var tw := create_tween()
	for i in 2:
		tw.tween_property(prev, "scale", Vector2(1.03, 1.03), 0.12)
		tw.tween_property(prev, "scale", Vector2.ONE, 0.12)
