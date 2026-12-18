extends ScreenBase
## Verdict. When solved, a short drama-style recap plays first: the key evidence
## photos appear one by one, the truth is written out, and a 「解決」 hanko is
## stamped with the case rank. Tap anywhere to skip the recap.

const MAX_RECAP_CARDS := 4
const SCREEN_MARGIN := 44
const SCROLL_EDGE_ROOM := 26

var solved := false
var rank := ""
var next_button: Button
var _recap: Control
var _recap_done := false
var _new_result := false
var _result_announced := false
var _hint_actions: VBoxContainer
var _hint_ad_pending := false


func _ready() -> void:
	var r := GameState.last_verdict
	solved = str(r.get("result", "")) == "correct"
	var record := GameState.record_mode
	# Back from the reconstruction: same verdict, no second stamp, sound or count.
	var again := GameState.verdict_seen
	GameState.verdict_seen = true
	_new_result = not again and not record
	if record:
		rank = str(Settings.ranks.get(GameState.case_id, ""))
		Bgm.play("solved", 1.0)
	elif solved:
		rank = Rank.compute(GameState.attempts, GameState.wrong_marks)
		if not again:
			Analytics.log_event("case_solved", {"case_id": GameState.case_id, "rank": rank,
				"attempts": GameState.attempts, "hints": GameState.hinted_clues.size()})

	var outer := UiKit.vbox(0)
	var screen := UiKit.screen_margin(outer, SCREEN_MARGIN)
	screen.add_theme_constant_override("margin_left", SCREEN_MARGIN - SCROLL_EDGE_ROOM)
	screen.add_theme_constant_override("margin_right", SCREEN_MARGIN - SCROLL_EDGE_ROOM)
	add_child(screen)
	var scroll := UiKit.vertical_scroll()
	outer.add_child(scroll)
	var v := UiKit.vbox(24)
	# The slanted sides and glow extend past the button's layout rectangle.
	# Clip the scroll area outside this padding and keep the text aligned with the footer.
	var scroll_content := _inset_content(v)
	scroll_content.add_theme_constant_override("margin_bottom", 16)
	scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(scroll_content)
	# The way on (next case / files / share / reinvestigate) stays pinned below the
	# scrolling text, so it is always on screen.
	var footer := UiKit.vbox(12)
	footer.name = "Footer"
	outer.add_child(_inset_content(footer))
	if not record:
		v.add_child(UiKit.label(UiText.t("attempts") % GameState.attempts, 24, UiKit.TEXT_DIM))
	var heading := str(r.get("title", ""))
	var feedback := str(r.get("text", ""))
	if not solved:
		var kind := _feedback_kind(r)
		heading = UiText.t("verdict_" + kind + "_title")
		feedback = UiText.t("verdict_" + kind + "_body")
	var title := UiKit.story_label(heading, 56, UiKit.ACCENT if solved else UiKit.HINT)
	title.name = "VerdictTitle"
	v.add_child(title)
	var panel := PanelContainer.new()
	var message := UiKit.story_label(feedback, 28)
	message.name = "VerdictFeedback"
	panel.add_child(message)
	v.add_child(panel)
	if not solved:
		_add_question_reviews(v, r)
		_hint_actions = UiKit.vbox(12)
		v.add_child(_hint_actions)
		_build_hint_actions()
	if solved:
		_add_epilogue(v)
		if Reconstruction.has_steps(GameState.case_data):
			var rec := UiKit.button(UiText.t("recon_open"), 84)
			rec.name = "ReconButton"
			ConsoleStyle.style_button(rec, ConsoleStyle.angled(ConsoleStyle.PANEL_HI, ConsoleStyle.GOLD, 0.2))
			ConsoleStyle.set_icon(rec, "timeline", 32, ConsoleStyle.GOLD)
			rec.add_theme_color_override("font_color", ConsoleStyle.GOLD)
			if UiKit.story_font():
				rec.add_theme_font_override("font", UiKit.story_font())
			rec.pressed.connect(func(): navigate.emit("reconstruction"))
			v.add_child(rec)
	v.add_child(UiKit.spacer())
	if record:
		if rank != "":
			v.add_child(UiKit.story_label("%s　%s" % [UiText.t("case_closed"), UiText.t("rank") % rank], 32, UiKit.ACCENT))
		next_button = UiKit.button(UiText.t("view_ending" if GameState.case_id == "case10" else "to_cases"), 100)
		ConsoleStyle.primary(next_button, "folder")
		next_button.pressed.connect(func(): navigate.emit("ending_montage" if GameState.case_id == "case10" else "cases"))
	elif solved:
		v.add_child(_rank_summary())
		var share_btn := UiKit.button(UiText.t("share_result"), 76)
		share_btn.name = "ShareButton"
		ConsoleStyle.set_icon(share_btn, "share", 30, ConsoleStyle.CYAN)
		share_btn.add_theme_constant_override("h_separation", 12)
		share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		share_btn.pressed.connect(share_result)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(share_btn)
		var nxt := next_case()
		var act_ends := not nxt.is_empty() and int(nxt.get("act", 1)) != Store.act_of(GameState.case_id)
		if not act_ends and not nxt.is_empty() and not Store.case_installed(nxt):
			nxt = {}  # next case not in this version yet: the case files are the way on
		if GameState.case_id == "case10":
			footer.add_child(row)
			next_button = UiKit.button(UiText.t("view_ending"), 100)
			ConsoleStyle.primary(next_button, "next")
			next_button.pressed.connect(func(): navigate.emit("ending_montage"))
		elif not nxt.is_empty():
			# Lead straight into the next case (or to the case pack if it is locked).
			next_button = UiKit.button(UiText.t("next_case"), 100)
			ConsoleStyle.primary(next_button, "next")
			if act_ends:
				next_button.pressed.connect(func(): _after_ad(navigate.emit.bind("interlude")))
			else:
				next_button.pressed.connect(func(): _after_ad(_go_next.bind(nxt)))
			var files := UiKit.button(UiText.t("to_cases"), 76)
			files.name = "FilesButton"
			files.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			files.pressed.connect(func(): _after_ad(navigate.emit.bind("cases")))
			row.add_child(files)
			footer.add_child(row)
			footer.add_child(next_button)
			next_button.name = "NextButton"
		else:
			footer.add_child(row)
			next_button = UiKit.button(UiText.t("to_cases"), 100)
			ConsoleStyle.primary(next_button, "folder")
			next_button.pressed.connect(func(): _after_ad(navigate.emit.bind("cases")))
	else:
		var report := ConsoleStyle.console_button(UiText.t("verdict_review_report"), "report", 82)
		report.name = "ReviewReportButton"
		report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		report.pressed.connect(func(): navigate.emit("report"))
		footer.add_child(report)
		next_button = UiKit.button(UiText.t("verdict_review_footage"), 84)
		ConsoleStyle.primary(next_button, "camera")
		next_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		next_button.pressed.connect(func(): navigate.emit("investigation"))
	if next_button.get_parent() == null:
		next_button.name = "NextButton"
		footer.add_child(next_button)

	if solved and _new_result:
		_prepare_recap()


func present_result() -> void:
	if not _new_result or is_queued_for_deletion():
		return
	if solved:
		_play_recap()
		if Review.should_ask(GameState.case_id, Settings.review_asked):
			_ask_review.call_deferred()
	else:
		_announce_result()


func _announce_result() -> void:
	if _result_announced:
		return
	_result_announced = true
	if solved:
		var track := "solved"
		if GameState.case_id == "case10" and Bgm.has_track("finale_epilogue"):
			track = "finale_epilogue"
		elif GameState.case_id == "case09" and Bgm.has_track("confession"):
			track = "confession"
		Bgm.play(track, 2.5)
	Sfx.play("verdict_correct" if solved else "verdict_wrong")
	Haptics.play("correct" if solved else "wrong")


func _inset_content(content: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", SCROLL_EDGE_ROOM)
	margin.add_theme_constant_override("margin_right", SCROLL_EDGE_ROOM)
	margin.add_child(content)
	return margin


func _rank_summary() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "RankSummary"
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 18))
	var body := UiKit.vbox(8)
	panel.add_child(body)
	body.add_child(UiKit.story_label("%s　%s" % [UiText.t("case_closed"), UiText.t("rank") % rank], 32, UiKit.ACCENT))
	var detail := UiKit.label(UiText.t("rank_detail") % [GameState.attempts, GameState.wrong_marks, rank], 22, UiKit.TEXT_DIM)
	detail.name = "RankDetail"
	body.add_child(detail)

	var real := Hint.real_clues(GameState.case_data)
	var real_found := 0
	for id in real:
		if GameState.found_clues.has(id):
			real_found += 1
	var tally := UiKit.label(UiText.t("clue_tally") % [GameState.found_clues.size(), real_found, real.size()], 22, ConsoleStyle.GOLD)
	tally.name = "ClueTally"
	body.add_child(tally)

	var divider := ColorRect.new()
	divider.color = ConsoleStyle.EDGE
	divider.custom_minimum_size.y = 1
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(divider)
	var rule := UiKit.label(UiText.t("rank_rule"), 18, UiKit.TEXT_DIM)
	rule.name = "VerdictRankRule"
	rule.add_theme_constant_override("line_spacing", 5)
	body.add_child(rule)
	return panel


func _feedback_kind(verdict: Dictionary) -> String:
	if verdict.get("result") == "partial_evidence":
		return "evidence"
	var wrong: Array = verdict.get("wrong_questions", [])
	return "partial" if wrong.size() < int(verdict.get("question_count", 0)) else "conclusion"


func _add_question_reviews(parent: VBoxContainer, verdict: Dictionary) -> void:
	var wrong: Array = verdict.get("wrong_questions", [])
	var weak: Array = verdict.get("weak_questions", [])
	var questions: Array = GameState.case_data.raw.get("report", {}).get("questions", [])
	var actions := UiKit.vbox(8)
	for i in questions.size():
		var qid := str(questions[i].get("id", ""))
		if not wrong.has(qid) and not weak.has(qid):
			continue
		var key := "review_conclusion" if wrong.has(qid) else "review_evidence"
		var topic := str(questions[i].get("topic", questions[i].get("prompt", "")))
		var title := UiText.t("review_question") % [i + 1, topic]
		var button := ConsoleStyle.console_button("%s\n%s" % [title, UiText.t(key)], "report", 86)
		button.name = "ReviewQuestion_" + qid
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(func():
			GameState.report_scroll = {"question": qid, "offset": 0}
			GameState.save_progress()
			navigate.emit("report"))
		actions.add_child(button)
	if actions.get_child_count() > 0:
		parent.add_child(actions)
	else:
		actions.free()


var _sharing := false
## The last share result: "shared", "saved" or "failed" (for the smoke test).
var share_status := ""
## The review prompt was handed to iOS (for the smoke test, false off iOS).
var review_requested := false


func _build_hint_actions() -> void:
	for child in _hint_actions.get_children():
		_hint_actions.remove_child(child)
		child.queue_free()
	if GameState.verdict_revealed:
		_add_star_clips(_hint_actions)
	elif not GameState.last_verdict.get("hint_clips", []).is_empty():
		var entitled := Store.no_ads()
		var button := UiKit.button(UiText.t("hint_show" if entitled else "hint_watch_ad"), 80)
		button.name = "VerdictHint"
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_color_override("font_color", UiKit.HINT)
		if entitled:
			ConsoleStyle.set_icon(button, "star", 30, UiKit.HINT)
		else:
			button.icon = UiKit.ad_icon(30)
		button.add_theme_constant_override("h_separation", 12)
		button.pressed.connect(_request_hint)
		_hint_actions.add_child(button)


func _request_hint() -> void:
	if _hint_ad_pending or GameState.verdict_revealed:
		return
	if Store.no_ads():
		Analytics.log_event("hint_free", {"case_id": GameState.case_id, "where": "verdict"})
		_reveal_hint()
		return
	_hint_ad_pending = true
	Analytics.log_event("hint_requested", {"case_id": GameState.case_id, "where": "verdict"})
	Ads.show_rewarded(_on_hint_ad_result)


func _on_hint_ad_result(result: String) -> void:
	_hint_ad_pending = false
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if result == "rewarded":
		Analytics.log_event("hint_rewarded", {"case_id": GameState.case_id, "where": "verdict"})
		_reveal_hint()
	else:
		_show_toast(UiText.t("hint_skipped" if result == "skipped" else "hint_no_ad"), UiKit.TEXT_DIM)


func _reveal_hint() -> void:
	_dismiss_toast()
	GameState.reveal_verdict()
	Sfx.play("card")
	Haptics.play("switch")
	_build_hint_actions()


func _add_star_clips(v: VBoxContainer) -> void:
	var clips: Array = GameState.last_verdict.get("hint_clips", [])
	if clips.is_empty():
		return
	v.add_child(UiKit.label(UiText.t("hint_label"), 26, UiKit.HINT))
	for clip_id in clips:
		var clip := GameState.case_data.clip_by_id(str(clip_id))
		var cam := GameState.case_data.camera(str(clip.get("camera", "")))
		var line := "★ %s %s  %s" % [cam.get("label", ""), cam.get("name", ""),
			GameState.case_data.slot_display(int(clip.get("slot", -1)), str(clip.get("camera", "")))]
		var l := UiKit.label(line, 26, UiKit.HINT)
		l.name = "StarClip"
		v.add_child(l)


## 「その後」: a few quiet lines on what happened next.
func _add_epilogue(v: VBoxContainer) -> void:
	var lines: Array = GameState.case_data.raw.get("epilogue", [])
	if lines.is_empty():
		return
	var panel := PanelContainer.new()
	panel.name = "Epilogue"
	var box := UiKit.vbox(10)
	panel.add_child(box)
	box.add_child(UiKit.story_label(UiText.t("epilogue_header"), 26, UiKit.ACCENT))
	for line in lines:
		box.add_child(UiKit.story_label(str(line), 24, UiKit.TEXT))
	v.add_child(panel)


## The case after this one in the case list ({} for the last case).
func next_case() -> Dictionary:
	var found := false
	for e in Store.cases:
		if found:
			return e
		if str(e.get("id", "")) == GameState.case_id:
			found = true
	return {}


## The only forced ad in the game: once, when leaving a solved case.
var _ad_shown := false


func _after_ad(then: Callable) -> void:
	if _ad_shown:
		then.call()
		return
	_ad_shown = true
	Ads.show_after_case(then)


func _go_next(entry: Dictionary) -> void:
	if Store.case_unlocked(entry) and Store.case_installed(entry) and GameState.start_case(str(entry["path"])):
		navigate.emit("briefing")
	else:
		navigate.emit("cases")


## Clues the solution relies on that the player actually found, in finding order.
func recap_clues() -> Array[String]:
	var wanted := {}
	var ev: Dictionary = GameState.case_data.raw.get("solution", {}).get("evidence", {})
	for q in ev:
		for id in ev[q]:
			wanted[str(id)] = true
	var out: Array[String] = []
	for id in GameState.found_clues:
		if wanted.has(id) and out.size() < MAX_RECAP_CARDS:
			out.append(id)
	return out


func _prepare_recap() -> void:
	_recap = ColorRect.new()
	_recap.name = "Recap"
	(_recap as ColorRect).color = Color("07090a")
	_recap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_recap.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			skip_recap())
	add_child(_recap)

	var head := UiKit.story_label(UiText.t("truth"), 44, UiKit.ACCENT, false)
	var top := maxf(0.0, UiKit.safe_insets().x - 50.0)
	head.position = Vector2(48, 90 + top)
	_recap.add_child(head)
	var hint := UiKit.label(UiText.t("tap_skip"), 20, UiKit.TEXT_DIM, false)
	hint.position = Vector2(48, 1210)
	_recap.add_child(hint)


func _play_recap() -> void:
	var ids := recap_clues()
	var y := 180.0 + maxf(0.0, UiKit.safe_insets().x - 50.0)
	for i in ids.size():
		if _recap_done:
			return
		var card := _photo_card(ids[i], i)
		card.position = Vector2(60 + (i % 2) * 40, y)
		card.modulate.a = 0.0
		card.scale = Vector2(1.08, 1.08)
		_recap.add_child(card)
		Sfx.play("card")
		Haptics.play("tick")
		var tw := create_tween()
		tw.tween_property(card, "modulate:a", 1.0, 0.25)
		tw.parallel().tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		y += 215.0
		await get_tree().create_timer(1.1).timeout
	if _recap_done:
		return
	await get_tree().create_timer(0.4).timeout
	if _recap_done:
		return
	_stamp()
	await get_tree().create_timer(2.2).timeout
	skip_recap()


func _photo_card(clue_id: String, i: int) -> Control:
	var clue := GameState.case_data.clue(clue_id)
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiKit.box(Color("efeae0"), 4, 10))
	row.rotation = deg_to_rad(-2.0 if i % 2 == 0 else 1.5)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	var pic := TextureRect.new()
	pic.texture = GameState.clue_photo(clue_id)
	pic.custom_minimum_size = Vector2(256, 144)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	h.add_child(pic)
	var t := UiKit.vbox(6)
	t.custom_minimum_size = Vector2(300, 0)
	t.add_child(UiKit.story_label(str(clue.get("title", "")), 26, Color("1d1d1d")))
	t.add_child(UiKit.story_label(str(clue.get("text", "")), 19, Color("444444")))
	h.add_child(t)
	row.size = Vector2(600, 170)
	row.pivot_offset = Vector2(300, 85)
	return row


## Red hanko 「解決」 with the rank, slammed onto the recap.
func _stamp() -> void:
	var seal := PanelContainer.new()
	seal.name = "Stamp"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = UiKit.ALERT
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(18)
	seal.add_theme_stylebox_override("panel", sb)
	var box := UiKit.vbox(0)
	seal.add_child(box)
	var stamp_text := UiText.t("solved_stamp")
	# 2 kanji / hangul fill the seal at 96 px; longer Latin words ("SOLVED") get smaller.
	var word := UiKit.story_label(stamp_text, 96 if stamp_text.length() <= 2 else 64, UiKit.ALERT, false)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(word)
	var rk := UiKit.story_label(UiText.t("rank") % rank, 30, UiKit.ALERT, false)
	rk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rk)
	_recap.add_child(seal)
	seal.reset_size()
	seal.pivot_offset = seal.size / 2.0
	seal.position = Vector2(540, 1060) - seal.size / 2.0
	seal.rotation = deg_to_rad(-12.0)
	seal.scale = Vector2(2.6, 2.6)
	seal.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(seal, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(seal, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if not _recap_done:
			_announce_result()
			_shake(_recap))


func _shake(node: Control) -> void:
	var base := node.position
	var tw := create_tween()
	for i in 5:
		tw.tween_property(node, "position", base + Vector2(randf_range(-10, 10), randf_range(-8, 8)), 0.03)
	tw.tween_property(node, "position", base, 0.04)


func skip_recap() -> void:
	if _recap_done or _recap == null:
		return
	_recap_done = true
	var tw := create_tween()
	tw.tween_property(_recap, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_announce_result)
	tw.tween_callback(_recap.queue_free)


## Store review prompt after Case 1 / Case 2 (once each), once the recap is over.
func _ask_review() -> void:
	var id := GameState.case_id
	await get_tree().create_timer(recap_clues().size() * 1.1 + 4.0).timeout
	if not is_inside_tree() or Settings.review_asked.has(id):
		return
	Settings.review_asked.append(id)
	Settings.save()
	review_requested = Review.request()
	Analytics.log_event("review_prompt", {"case_id": id, "shown": review_requested})


## Spoiler-free result image (case, rank, time) to the share sheet.
func share_result() -> void:
	if _sharing:
		return
	_sharing = true
	UiKit.click(self)
	var info := ShareCard.info_for_current_case(rank)
	var img: Image = await ShareCard.render(self, info)
	var text := ShareCard.message(info)
	share_status = ShareCard.share(img, text)
	Analytics.log_event("share_result", {"case_id": GameState.case_id, "rank": rank, "status": share_status})
	if share_status == "saved":
		_show_toast(UiText.t("share_saved"))
	_sharing = false
