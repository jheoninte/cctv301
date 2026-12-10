extends ScreenBase
## Verdict. When solved, a short drama-style recap plays first: the key evidence
## photos appear one by one, the truth is written out, and a 「解決」 hanko is
## stamped with the case rank. Tap anywhere to skip the recap.

const MAX_RECAP_CARDS := 4

var solved := false
var rank := ""
var next_button: Button
var _recap: Control
var _recap_done := false


func _ready() -> void:
	var r := GameState.last_verdict
	solved = str(r.get("result", "")) == "correct"
	var record := GameState.record_mode
	# Back from the reconstruction: same verdict, no second stamp, sound or count.
	var again := GameState.verdict_seen
	GameState.verdict_seen = true
	if record:
		rank = str(Settings.ranks.get(GameState.case_id, ""))
		Bgm.play("solved", 1.0)
	elif solved:
		rank = Rank.compute(GameState.attempts, GameState.wrong_marks)
		if not again:
			Settings.set_solved(GameState.case_id, rank)
			Analytics.log_event("case_solved", {"case_id": GameState.case_id, "rank": rank,
				"attempts": GameState.attempts, "hints": GameState.hinted_clues.size()})
		Bgm.play("solved", 2.5)
	if not again and not record:
		Sfx.play("verdict_correct" if solved else "verdict_wrong")
		Haptics.play("correct" if solved else "wrong")

	var outer := UiKit.vbox(0)
	add_child(UiKit.screen_margin(outer, 44))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var v := UiKit.vbox(24)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	# The way on (next case / files / share / reinvestigate) stays pinned below the
	# scrolling text, so it is always on screen.
	var footer := UiKit.vbox(12)
	footer.name = "Footer"
	outer.add_child(footer)
	if not record:
		v.add_child(UiKit.label(UiText.t("attempts") % GameState.attempts, 24, UiKit.TEXT_DIM))
	v.add_child(UiKit.story_label(str(r.get("title", "")), 56, UiKit.ACCENT if solved else UiKit.HINT))
	if str(r.get("result", "")).begins_with("partial"):
		# Partly right: say a little more with each try (or all of it after a hint).
		_partial = UiKit.vbox(18)
		_partial.name = "PartialDetail"
		v.add_child(_partial)
		_build_partial()
	else:
		var panel := PanelContainer.new()
		panel.add_child(UiKit.story_label(str(r.get("text", "")), 28))
		v.add_child(panel)
		if not solved:
			_add_star_clips(v)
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
		next_button = UiKit.button(UiText.t("to_cases"), 100)
		ConsoleStyle.primary(next_button, "folder")
		next_button.pressed.connect(func(): navigate.emit("cases"))
	elif solved:
		var closed := UiKit.story_label("%s　%s" % [UiText.t("case_closed"), UiText.t("rank") % rank], 32, UiKit.ACCENT)
		v.add_child(closed)
		var detail := UiKit.label(UiText.t("rank_detail") % [GameState.attempts, GameState.wrong_marks, rank], 22, UiKit.TEXT_DIM)
		detail.name = "RankDetail"
		v.add_child(detail)
		# Now it can be told: how many of the logged things were real clues.
		var real := Hint.real_clues(GameState.case_data)
		var real_found := 0
		for id in real:
			if GameState.found_clues.has(id):
				real_found += 1
		var tally := UiKit.label(UiText.t("clue_tally") % [GameState.found_clues.size(), real_found, real.size()], 22, ConsoleStyle.GOLD)
		tally.name = "ClueTally"
		v.add_child(tally)
		v.add_child(UiKit.label(UiText.t("rank_rule"), 18, Color(UiKit.TEXT_DIM, 0.8)))
		var share_btn := UiKit.button(UiText.t("share_result"), 76)
		share_btn.name = "ShareButton"
		ConsoleStyle.set_icon(share_btn, "share", 30, ConsoleStyle.CYAN)
		share_btn.add_theme_constant_override("h_separation", 12)
		share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		share_btn.pressed.connect(share_result)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(share_btn)
		_share_note = UiKit.label("", 20, UiKit.TEXT_DIM)
		_share_note.name = "ShareNote"
		_share_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(_share_note)
		var nxt := next_case()
		var act_ends := not nxt.is_empty() and int(nxt.get("act", 1)) != Store.act_of(GameState.case_id)
		if not act_ends and not nxt.is_empty() and not Store.case_installed(nxt):
			nxt = {}  # next case not in this version yet: the case files are the way on
		if not nxt.is_empty():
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
		next_button = UiKit.button(UiText.t("reinvestigate"), 100)
		ConsoleStyle.primary(next_button, "search")
		next_button.pressed.connect(func(): navigate.emit("investigation"))
	if next_button.get_parent() == null:
		next_button.name = "NextButton"
		footer.add_child(next_button)

	if solved and not record and not again:
		_play_recap.call_deferred()
		if Review.should_ask(GameState.case_id, Settings.review_asked):
			_ask_review.call_deferred()


var _partial: VBoxContainer
var _share_note: Label
var _sharing := false
## The last share result: "shared", "saved" or "failed" (for the smoke test).
var share_status := ""
## The review prompt was handed to iOS (for the smoke test, false off iOS).
var review_requested := false


func _build_partial() -> void:
	for c in _partial.get_children():
		_partial.remove_child(c)
		c.queue_free()
	var r := GameState.last_verdict
	var stage := GameState.verdict_stage()
	var evidence_only := str(r.get("result", "")) == "partial_evidence"
	var off: Array = r.get("weak_questions" if evidence_only else "wrong_questions", [])
	var panel := PanelContainer.new()
	var box := UiKit.vbox(12)
	panel.add_child(box)
	var count_key := "partial_evidence_count" if evidence_only else "partial_count"
	var count := UiKit.story_label(UiText.t(count_key) % [off.size(), int(r.get("question_count", 0))], 28)
	count.name = "PartialCount"
	box.add_child(count)
	if stage >= 2:
		# Which questions, each with its own advice.
		var misses: Dictionary = r.get("misses", {})
		var general := false
		for qid in off:
			var line := UiKit.story_label("・" + Verdict.question_prompt(GameState.case_data, str(qid)), 24, UiKit.HINT)
			line.name = "OffQuestion"
			box.add_child(line)
			if misses.has(qid):
				var advice := UiKit.story_label(str(misses[qid]), 23, UiKit.TEXT_DIM)
				advice.name = "OffAdvice"
				box.add_child(advice)
			else:
				general = true
			# The evidence photos that do not back this answer get a ✕.
			var bad: Array = r.get("bad_picks", {}).get(qid, [])
			if not bad.is_empty():
				box.add_child(_bad_photos(bad))
		if general or off.is_empty():
			var case_text: Dictionary = GameState.case_data.raw.get("verdicts", {}).get(str(r.get("result", "")), {})
			box.add_child(UiKit.story_label(str(case_text.get("text", r.get("text", ""))), 23, UiKit.TEXT_DIM))
	else:
		box.add_child(UiKit.story_label(UiText.t("partial_keep_looking"), 24, UiKit.TEXT_DIM))
	_partial.add_child(panel)
	if GameState.answer_shown:
		_partial.add_child(_answer_box(off))
	elif stage >= 4:
		# Still stuck after several reports: the answer, for one ad (free with no-ads).
		var ans := UiKit.button(UiText.t("answer_show"), 80)
		ans.name = "AnswerButton"
		ans.add_theme_color_override("font_color", UiKit.HINT)
		if Store.no_ads():
			ConsoleStyle.set_icon(ans, "star", 30, UiKit.HINT)
		else:
			ans.icon = UiKit.ad_icon(30)
		ans.add_theme_constant_override("h_separation", 12)
		ans.pressed.connect(_on_answer)
		_partial.add_child(ans)
	if stage >= 3:
		_add_star_clips(_partial)
	else:
		# A hint tells it all now: free with 広告なし＋ヒント無制限, else one rewarded ad.
		var hint := UiKit.button(UiText.t("verdict_hint"), 80)
		hint.name = "VerdictHint"
		hint.add_theme_color_override("font_color", UiKit.HINT)
		if Store.no_ads():
			ConsoleStyle.set_icon(hint, "star", 30, UiKit.HINT)
		else:
			hint.icon = UiKit.ad_icon(30)
		hint.add_theme_constant_override("h_separation", 12)
		hint.pressed.connect(_on_verdict_hint)
		_partial.add_child(hint)
		_partial.add_child(UiKit.label(UiText.t("verdict_hint_note"), 20, UiKit.TEXT_DIM))


func _on_verdict_hint() -> void:
	if Store.no_ads():
		reveal()
		return
	Analytics.log_event("hint_requested", {"case_id": GameState.case_id, "where": "verdict"})
	Ads.show_rewarded(func(result: String):
		if not is_inside_tree():
			return
		if result == "rewarded":
			Analytics.log_event("hint_rewarded", {"case_id": GameState.case_id, "where": "verdict"})
			reveal()
		else:
			Ads.preload_ad())


func _on_answer() -> void:
	if Store.no_ads():
		show_answer()
		return
	Analytics.log_event("hint_requested", {"case_id": GameState.case_id, "where": "answer"})
	Ads.show_rewarded(func(result: String):
		if not is_inside_tree():
			return
		if result == "rewarded":
			Analytics.log_event("hint_rewarded", {"case_id": GameState.case_id, "where": "answer"})
			show_answer()
		else:
			Ads.preload_ad())


## 答えを見る (also used by the smoke test): the answers go into the report draft.
func show_answer() -> void:
	GameState.show_answer()
	Sfx.play("card")
	Haptics.play("switch")
	_build_partial()


func _answer_box(off: Array) -> Control:
	var c := GameState.case_data
	var sol: Dictionary = c.raw.get("solution", {})
	var panel := PanelContainer.new()
	panel.name = "AnswerBox"
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.GOLD, 0.3, ConsoleStyle.PANEL_HI, 6, 16))
	var box := UiKit.vbox(10)
	panel.add_child(box)
	for qid in off:
		box.add_child(UiKit.story_label("・" + Verdict.question_prompt(c, str(qid)), 23, UiKit.HINT))
		box.add_child(UiKit.story_label(UiText.t("answer_line") % Verdict.answer_label(c, str(qid)), 24))
		var names := PackedStringArray()
		for id in sol.get("evidence", {}).get(qid, []):
			names.append(UiText.t("evidence_where") % [str(c.clue(str(id)).get("title", id)), c.clue_where(str(id))])
		box.add_child(UiKit.story_label(UiText.t("answer_evidence") % " / ".join(names), 21, UiKit.TEXT_DIM))
	box.add_child(UiKit.label(UiText.t("answer_note"), 20, ConsoleStyle.GOLD))
	return panel


## Small evidence photos with a red ✕: picked, but they do not back the answer.
func _bad_photos(ids: Array) -> Control:
	var row := HBoxContainer.new()
	row.name = "BadPicks"
	row.add_theme_constant_override("separation", 10)
	for id in ids:
		var pic := TextureRect.new()
		pic.texture = GameState.clue_photo(str(id))
		pic.custom_minimum_size = Vector2(132, 84)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.modulate = Color(1, 1, 1, 0.7)
		var x := UiKit.label("×", 64, UiKit.ALERT, false)
		x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pic.add_child(x)
		row.add_child(pic)
	return row


## Show everything about this partly right report (also used by the smoke test).
func reveal() -> void:
	GameState.reveal_verdict()
	Sfx.play("card")
	Haptics.play("switch")
	_build_partial()


func _add_star_clips(v: VBoxContainer) -> void:
	var clips: Array = GameState.last_verdict.get("hint_clips", [])
	if clips.is_empty():
		return
	v.add_child(UiKit.label(UiText.t("hint_label"), 26, UiKit.HINT))
	for clip_id in clips:
		var clip := GameState.case_data.clip_by_id(str(clip_id))
		var cam := GameState.case_data.camera(str(clip.get("camera", "")))
		var line := "★ %s %s  %s" % [cam.get("label", ""), cam.get("name", ""),
			GameState.case_data.slot_time(int(clip.get("slot", -1)))]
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


func _play_recap() -> void:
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

	var ids := recap_clues()
	var y := 180.0 + top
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
		Sfx.play("stamp")
		Haptics.play("stamp")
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
	if is_instance_valid(_share_note) and share_status == "saved":
		_share_note.text = UiText.t("share_saved")
	_sharing = false
