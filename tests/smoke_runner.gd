extends Node
## End-to-end smoke test that drives the real UI. Run:
##   godot --headless --path . -- --smoke
## Prints "SMOKE OK" and exits 0 on success.
## With a window (not --headless), add --shots=<dir> to save a PNG of each screen.

var main: Node
var shots_dir := ""
var _start_lang := ""


func _ready() -> void:
	_start_lang = L10n.current()
	main = get_parent()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
	_run.call_deferred()


func _fail(msg: String) -> void:
	printerr("SMOKE FAIL: " + msg)
	get_tree().quit(1)


func _frames(n: int = 2) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	if shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	# Let the screen-change veil clear so the shot shows the screen itself.
	while main._dark != null and main._dark.modulate.a > 0.02:
		await get_tree().process_frame
	# ...and any screen effect (file cover, REC, ...) is gone.
	while main.get_children().any(func(c: Node): return c.name.begins_with("Transition_")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots_dir)
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(shot_name + ".png"))


func _run() -> void:
	await _frames()
	var first: String = main.current_name
	if first != ("title" if Settings.prologue_seen else "prologue"):
		return _fail("wrong first screen: " + first)
	# Prologue: plays on its own, can be skipped, and opens Case 1.
	main.go("prologue")
	await _frames()
	var pro = main.current
	if pro.find_child("SkipButton", true, false) == null:
		return _fail("prologue has no skip button")
	if shots_dir != "" and DisplayServer.get_name() != "headless":
		await get_tree().create_timer(9.0).timeout
		await _shot("0a_prologue_courier")
		await get_tree().create_timer(7.9).timeout
		await _shot("0b_prologue_look")
	pro.skip()
	await _frames()
	if not pro.start_button.visible or not Settings.prologue_seen:
		return _fail("skip did not reach the final card")
	await get_tree().create_timer(2.5).timeout
	await _shot("0c_prologue_end")
	pro._on_start_case()
	await _frames()
	if main.current_name != "briefing" or GameState.case_id != "case01":
		return _fail("prologue did not open case01 briefing")
	Settings.solved.clear()  # a fresh player: the title's main button opens the case files
	main.go("title")
	await _frames(3)
	await get_tree().create_timer(0.6).timeout
	await _shot("1_title")
	if main.current_name != "title":
		return _fail("title did not open")
	main.current._on_start()
	await _frames()
	if main.current_name != "cases":
		return _fail("start did not open the case list")
	await _shot("1b_cases")
	# Cases are free and open in order: case02 is locked until case01 is solved.
	Store.debug_reset()
	Settings.solved.clear()
	main.current._rebuild()
	await _frames()
	if Store.no_ads():
		return _fail("no-ads owned after reset")
	if main.current.find_child("Buy_noads", true, false) == null:
		return _fail("no buy button for no-ads")
	var locked: Button = main.current.find_child("Case_case02", true, false)
	if locked == null or locked.modulate.a > 0.9:
		return _fail("case02 not shown as locked before case01 is solved")
	# Tapping a locked case says how to open it instead of doing nothing.
	main.current.open_case("case02")
	await _frames()
	if main.current_name != "cases" or main.current._status.text == "":
		return _fail("locked case tap gave no feedback")
	await _shot("1c_locked_tap")
	main.current.buy("noads")
	await _frames(3)
	if not Store.no_ads() or main.current.find_child("Buy_noads", true, false) != null:
		return _fail("debug purchase did not remove ads")
	Store.debug_reset()
	await _frames()
	# Options: text size and language switch rebuild the screen.
	main.go("options")
	await _frames()
	main.current.set_text_size(1)
	await _frames()
	if Settings.text_size != 1 or main.current_name != "options":
		return _fail("text size option did not apply")
	if main.current.find_child("SupportButton", true, false) == null or main.current.find_child("ShareAppButton", true, false) == null:
		return _fail("options has no support / share-with-friends button")
	var no_ads_first: Node = main.current.find_child("NoAdsCard", true, false)
	if not Store.no_ads() and (no_ads_first == null or no_ads_first.get_index() != 0):
		return _fail("the no-ads offer is not at the top of Options")
	main.current.share_app()
	if main.current.share_status != "copied" or not main.current.share_text.ends_with(ShareCard.STORE_URL):
		return _fail("share with friends did not give the link (%s)" % main.current.share_status)
	await _shot("1d_options")
	main.current.set_language("en")
	await _frames()
	if L10n.current() != "en" or main.current.find_child("BackButton", true, false).text != "Back":
		return _fail("language option did not switch to English")
	main.current.set_language("")
	L10n.set_lang(_start_lang)
	UiKit.reset_fonts()
	main.theme = UiKit.make_theme()
	Store.reload_index()
	main.current.set_text_size(0)
	await _frames()
	main.go("cases")
	await _frames()
	main.current.open_case("case01")
	await _frames()
	if main.current_name != "briefing":
		return _fail("case01 did not open briefing")
	await _shot("2_briefing")
	# Report before any evidence: the evidence fields say so and can't be opened.
	GameState.found_clues.clear()
	main.go("report")
	await _frames()
	for qid in main.current._slots:
		if main.current._slots[qid].size() != 2:
			return _fail("question %s does not ask for two clues" % qid)
		for slot in main.current._slots[qid]:
			if not slot.disabled or slot.text != UiText.t("no_evidence_yet"):
				return _fail("evidence slot usable with no evidence")
	if main.current._slots.size() < 3:
		return _fail("report has fewer than 3 questions")
	await _shot("4b_report_empty")
	main.go("investigation")
	await _frames(3)
	var inv = main.current

	# Placeholder playback must advance on its own.
	await get_tree().create_timer(0.5).timeout
	if inv.player.get_time() <= 0.0:
		return _fail("placeholder clip does not play")
	# Pausing, then switching clip, must not leave the new clip frozen.
	inv.player.pause()
	inv.select("C2", 1)
	await get_tree().create_timer(0.6).timeout
	if inv.player.get_time() <= 0.05:
		return _fail("clip frozen after pause + switch")

	# Guided tutorial: watch -> pauses on the clue -> mark -> camera -> slot -> report.
	inv.select("C1", 0)
	await _frames()
	inv.start_guide()
	if inv.guide_step != "watch":
		return _fail("guide did not start")
	var first_a: Dictionary = inv.current_clip()["anomalies"][0]
	inv.player.seek(float(first_a["start"]) + 1.2)
	inv.player.play()
	await _frames(3)
	if inv.guide_step != "mark":
		return _fail("guide did not stop on the clue (step %s)" % inv.guide_step)
	await get_tree().create_timer(0.4).timeout
	await _shot("3d_coach_mark")
	inv._on_mark()
	await get_tree().create_timer(2.0).timeout
	if inv.guide_step != "camera":
		return _fail("guide did not move to camera step")
	await _shot("3e_coach_camera")
	inv.select("C2", 0)
	await _frames(2)
	if inv.guide_step != "slot":
		return _fail("guide did not move to slot step")
	inv.select("C2", 1)
	await _frames(2)
	if inv.guide_step != "report" or not Settings.tutorial_done:
		return _fail("guide did not reach the report step")
	await _shot("3f_coach_report")
	inv.end_guide()
	await _frames()

	# Hint button: no ad plugin here, so the debug stand-in rewards at once. It stars the clue's
	# camera and time slot and can jump straight to that clip.
	var hint_clue := GameState.next_hint_clue()
	if hint_clue == "":
		return _fail("no hint available at the start")
	inv.open_hint()
	await _frames()
	await _shot("3g_hint_offer")
	var hint_go: Button = inv.find_child("HintGoButton", true, false)
	if hint_go == null:
		return _fail("hint dialog has no button")
	hint_go.pressed.emit()
	await _frames()
	var hint_clip := GameState.case_data.clip_by_id(str(GameState.case_data.clue(hint_clue).get("clip", "")))
	if not GameState.hint_clips.has(str(hint_clip.get("id"))) or not GameState.hinted_clues.has(hint_clue):
		return _fail("hint did not star clip %s" % hint_clip.get("id"))
	if not inv._camera_buttons[str(hint_clip["camera"])].text.begins_with("★"):
		return _fail("hinted camera tab has no star")
	await _shot("3h_hint_given")
	var hint_jump: Button = inv.find_child("HintToClipButton", true, false)
	if hint_jump == null:
		return _fail("hint has no jump button")
	hint_jump.pressed.emit()
	await _frames()
	if inv.current_clip().get("id") != hint_clip.get("id"):
		return _fail("hint jump went to %s" % inv.current_clip().get("id"))
	GameState.hint_clips.clear()

	# Visit every clip and mark once.
	var c: CaseData = GameState.case_data
	for cam in c.cameras:
		for s in c.slots.size():
			inv.select(str(cam["id"]), s)
			await _frames(1)
			var anomalies: Array = inv.current_clip().get("anomalies", [])
			if not anomalies.is_empty():
				inv.player.seek(float(anomalies[0].get("start", 0.0)) + 0.1)
			var before := GameState.found_clues.size()
			inv._on_mark()
			if before == 0 and GameState.found_clues.size() == 1 and shots_dir != "":
				await get_tree().create_timer(0.4).timeout
				await _shot("3a_photo")
				await get_tree().create_timer(1.4).timeout
	# Everything found: the hint says so and offers no ad.
	inv.open_hint()
	await _frames()
	if inv.find_child("HintGoButton", true, false) != null:
		return _fail("hint offered with every clue found")
	inv._close_hint()
	await _frames()
	var expected := c.clues.size()
	if GameState.found_clues.size() != expected:
		return _fail("found %d clues, expected %d" % [GameState.found_clues.size(), expected])
	if GameState.viewed_clips.size() != c.clips.size():
		return _fail("not all clips marked viewed")
	inv.select("C2", 1)
	await get_tree().create_timer(1.2).timeout
	await _shot("3_investigation")

	# Evidence card detail jumps to its clip at the marked time.
	inv.show_clue_detail("courier_stairs")
	await _frames()
	await _shot("3b_clue_detail")
	var to_clip: Button = inv.find_child("ToClipButton", true, false)
	if to_clip == null:
		return _fail("clue detail has no jump button")
	to_clip.pressed.emit()
	await _frames()
	if inv.current_clip().get("id") != "06":
		return _fail("jump went to clip %s, expected 06" % inv.current_clip().get("id"))
	if absf(inv.player.get_time() - float(GameState.found_at["courier_stairs"])) > 0.5:
		return _fail("jump did not seek to the marked time")

	# 0.5x slow motion.
	inv.set_slow(true)
	if inv.player.speed != 0.5 or not inv.find_child("SlowButton", true, false).button_pressed:
		return _fail("slow motion did not turn on")
	inv.set_slow(false)

	# ≡ menu: options and back keeps the case and its evidence.
	var had := GameState.found_clues.size()
	inv.open_menu()
	await _frames()
	if inv.find_child("MenuCases", true, false) == null or inv.find_child("MenuTitle", true, false) == null:
		return _fail("investigation menu has no way out")
	await _shot("3d_menu")
	inv._menu_go("options")
	await _frames()
	if main.current_name != "options":
		return _fail("menu did not open options")
	main.current.find_child("BackButton", true, false).pressed.emit()
	await _frames(3)
	if main.current_name != "investigation" or GameState.found_clues.size() != had:
		return _fail("back from options did not resume the case")
	inv = main.current
	if inv.current_camera != "C3" or inv.current_slot != 1 or absf(inv.player.get_time() - float(GameState.found_at["courier_stairs"])) > 0.6:
		return _fail("back from options lost the camera / time slot being watched (%s %d)" % [inv.current_camera, inv.current_slot])
	if inv._count_label.text != str(had) or inv.find_child("AllFound", true, false).visible:
		return _fail("evidence counter tells more than how many were logged")
	if had == GameState.case_data.clues.size():
		await _shot("3e_all_found")

	# First-run tutorial pages through and is remembered.
	inv._show_tutorial()
	await _frames()
	await _shot("3c_tutorial")
	inv._tutorial.queue_free()

	# Wrong report -> hints -> back to investigation.
	main.go("report")
	await _frames()
	var rep = main.current
	rep.fill({"what": "abducted"}, {"what": ["bigger_bag"]})
	await _frames()
	var chosen_btn: Button = rep._answer_buttons["what"]["abducted"]
	var other_btn: Button = rep._answer_buttons["what"]["left"]
	if not chosen_btn.button_pressed or other_btn.button_pressed \
			or chosen_btn.get_theme_color("font_color") != UiKit.ACCENT:
		return _fail("chosen answer is not marked")
	if shots_dir != "":
		await get_tree().create_timer(0.6).timeout
	await _shot("4a_report_partial")
	# Evidence comes from a photo grid; a clue already in the other slot is greyed out.
	rep.open_picker("what", 1)
	await _frames()
	var grid = rep.find_child("EvidenceGrid", true, false)
	if grid == null:
		return _fail("evidence grid did not open")
	var used_card: Button = grid.find_child("Pick_bigger_bag", true, false)
	var free_card: Button = grid.find_child("Pick_small_bag", true, false)
	if used_card == null or used_card.find_child("SwapTag", true, false) == null or free_card == null \
			or free_card.find_child("SwapTag", true, false) != null:
		return _fail("a clue in the other slot is not marked for swapping")
	if shots_dir != "":
		await get_tree().create_timer(0.4).timeout
	await _shot("4c_report_grid")
	free_card.pressed.emit()
	await _frames()
	if rep.find_child("EvidenceGrid", true, false) != null or rep._evidence["what"] != ["bigger_bag", "small_bag"]:
		return _fail("picking from the grid did not fill the slot")
	# Tapping the clue that is in the other slot swaps the two.
	rep.open_picker("what", 1)
	await _frames()
	rep.pick("bigger_bag")
	await _frames()
	if rep._evidence["what"] != ["small_bag", "bigger_bag"]:
		return _fail("picking the other slot's clue did not swap (%s)" % [rep._evidence["what"]])
	main.current.fill({"what": "abducted", "when": "t0310", "box": "resident_took", "courier": "third_party"},
		{"what": ["bigger_bag", "small_bag"], "when": ["white_sneakers", "door_closing"],
		"box": ["box_gone", "courier_stairs"], "courier": ["courier_return", "no_label_box"]})
	await _shot("4_report")
	if main.current._submit.disabled:
		return _fail("submit disabled after filling report")
	main.current._on_submit()
	await _frames()
	if main.current_name != "verdict" or GameState.last_verdict.get("result") != "wrong":
		return _fail("wrong report not judged wrong")
	if GameState.hint_clips.is_empty():
		return _fail("no hints after wrong report")
	await _shot("5_verdict_wrong")

	# Correct report. The answers from the wrong report are still filled in.
	main.go("report")
	await _frames()
	if not main.current.is_picker_chosen("what") or not main.current.is_picker_chosen("courier", true):
		return _fail("report answers were cleared after reinvestigating")
	# A wrong time alone: partial, with that question's own advice.
	main.current.fill({"what": "left", "when": "t0400"}, {})
	main.current._on_submit()
	await _frames()
	if GameState.last_verdict.get("result") != "partial":
		return _fail("wrong time judged %s" % GameState.last_verdict.get("result"))
	# First partly right report: only how many are off, no ★ clips yet.
	var pv = main.current
	if pv.find_child("PartialCount", true, false) == null or pv.find_child("OffQuestion", true, false) != null \
			or pv.find_child("StarClip", true, false) != null or pv.find_child("VerdictHint", true, false) == null:
		return _fail("first partial verdict tells too much or too little")
	await _shot("5b_verdict_partial")
	pv.reveal()
	await _frames()
	if pv.find_child("OffQuestion", true, false) == null or pv.find_child("StarClip", true, false) == null \
			or pv.find_child("VerdictHint", true, false) != null or GameState.hint_clips.is_empty():
		return _fail("verdict hint did not reveal the questions and clips")
	await _shot("5c_verdict_revealed")
	if not GameState.hint_segments.has("13"):
		return _fail("the ★ clip has no marked part to watch")
	# Still stuck by the 4th partly right report: the answer, for one ad.
	GameState.partial_reports = 4
	GameState.verdict_revealed = false
	pv._build_partial()
	await _frames()
	if pv.find_child("AnswerButton", true, false) == null:
		return _fail("no answer button on the 4th partly right report")
	pv.show_answer()
	await _frames()
	if pv.find_child("AnswerBox", true, false) == null or str(GameState.report_answers.get("when", "")) != "t0310":
		return _fail("showing the answer did not fill the report")
	await _shot("5d_verdict_answer")
	main.go("report")
	await _frames()
	main.current.fill({"what": "left", "when": "t0310"}, {})
	main.current._on_submit()
	await _frames()
	if GameState.last_verdict.get("result") != "correct":
		return _fail("correct report judged %s" % GameState.last_verdict.get("result"))
	var verdict = main.current
	if verdict.recap_clues().is_empty():
		return _fail("solved recap has no evidence cards")
	if not Settings.ranks.has("case01"):
		return _fail("rank not saved")
	if verdict.find_child("Epilogue", true, false) == null or verdict.find_child("RankDetail", true, false) == null:
		return _fail("solved verdict has no epilogue / rank detail")
	if verdict.next_case().get("id", "") != "case02":
		return _fail("no next case after case01")
	if not Store.case_unlocked(verdict.next_case()):
		return _fail("case02 not unlocked after solving case01")
	if shots_dir != "" and DisplayServer.get_name() != "headless":
		await get_tree().create_timer(verdict.recap_clues().size() * 1.1 + 1.0).timeout
		await _shot("6a_recap_stamp")
	verdict.skip_recap()
	await get_tree().create_timer(0.7).timeout
	await _shot("6_verdict_correct")
	# Share card: renders (when there is a renderer) and is saved for the share sheet.
	if not Review.should_ask("case01", []):
		return _fail("solving case 1 would not ask for a review")
	if verdict.find_child("ShareButton", true, false) == null:
		return _fail("solved verdict has no share button")
	var card := ShareCard.build(ShareCard.info_for_current_case(verdict.rank))
	if card.size != Vector2(ShareCard.SIZE) or str(ShareCard.info_for_current_case("S").get("time", "")) == "":
		return _fail("share card is incomplete")
	card.free()
	if not ShareCard.message(ShareCard.info_for_current_case("S")).ends_with(ShareCard.STORE_URL):
		return _fail("share text has no App Store link")
	if main.current.find_child("Footer", true, false) == null or not main.current.find_child("Footer", true, false).is_ancestor_of(main.current.next_button):
		return _fail("next case button is not pinned below the text")
	if shots_dir != "":
		var img: Image = await ShareCard.render(self, ShareCard.info_for_current_case(verdict.rank))
		if img == null:
			return _fail("share card did not render")
		img.save_png(shots_dir.path_join("6c_share_card.png"))
		verdict.share_result()
		await get_tree().create_timer(0.3).timeout
		if verdict.share_status != "saved":
			return _fail("share result was %s" % verdict.share_status)
	# Reconstruction: steps play in order, and closing it comes back to the same verdict.
	var rec_btn: Button = verdict.find_child("ReconButton", true, false)
	if rec_btn == null:
		return _fail("solved verdict has no reconstruction button")
	var solved_count := Analytics.recent.filter(func(e): return e["name"] == "case_solved").size()
	rec_btn.pressed.emit()
	await _frames(3)
	if main.current_name != "reconstruction" or main.current.step != 0:
		return _fail("reconstruction did not open at step 1")
	await get_tree().create_timer(0.8).timeout
	await _shot("6b_reconstruction")
	main.current.go_step(3)
	await _frames()
	if main.current.step != 3:
		return _fail("reconstruction step did not change")
	main.current.go_step(99)
	await _frames()
	main.current._next.pressed.emit()
	await _frames(3)
	if main.current_name != "verdict" or main.current.find_child("Recap", true, false) != null:
		return _fail("closing the reconstruction did not return to the verdict quietly")
	if Analytics.recent.filter(func(e): return e["name"] == "case_solved").size() != solved_count:
		return _fail("returning to the verdict counted the solve twice")
	for ev in ["prologue_skip", "case_start", "clue_found", "hint_requested", "hint_rewarded",
			"report_submit", "case_solved", "purchase_start"]:
		if Analytics.last(ev).is_empty():
			return _fail("analytics event %s was not logged" % ev)
	if Analytics.last("case_solved")["params"].get("case_id") != "case01":
		return _fail("case_solved has no case id")
	var clues_found := GameState.found_clues.size()
	var attempts := GameState.attempts
	# A solved case in the list asks: look at the record, or investigate again.
	main.go("cases")
	await _frames()
	main.current.open_case("case01")
	await _frames()
	if main.current.find_child("SolvedChoice", true, false) == null:
		return _fail("tapping a solved case did not offer record / replay")
	await _shot("7_solved_choice")
	main.current.find_child("ViewRecord", true, false).pressed.emit()
	await _frames(3)
	if main.current_name != "verdict" or not GameState.record_mode or main.current.find_child("ReconButton", true, false) == null:
		return _fail("case record did not open")
	if main.current.find_child("RankDetail", true, false) != null:
		return _fail("case record recomputed the rank")
	await _shot("7b_case_record")
	main.go("cases")
	await _frames()
	main.current.open_case("case01")
	await _frames()
	main.current.find_child("ReplayCase", true, false).pressed.emit()
	await _frames()
	if main.current_name != "briefing" or not GameState.found_clues.is_empty() or Settings.ranks.get("case01", "") == "":
		return _fail("replaying a solved case did not start fresh with the rank kept")
	# Season file: act headers, and cases not in this version show as coming soon.
	main.go("cases")
	await _frames()
	if main.current.find_child("Act_1", true, false) == null or main.current.find_child("Act_2", true, false) == null:
		return _fail("case files have no act headers")
	var coming_id := ""
	for e in Store.cases:
		if not Store.case_installed(e):
			coming_id = str(e.get("id", ""))
			break
	if coming_id != "":
		var coming := main.current.find_child("Case_" + coming_id, true, false) as Button
		if coming == null or not coming.disabled:
			return _fail("a case not in this version should be listed but closed")
	await _shot("8_case_files_acts")
	# End of act 1: after case 4 the interlude names act 2 and leads to the case files.
	var saved_solved := Settings.solved.duplicate()
	for e in Store.cases:
		if Store.case_installed(e):
			Settings.solved[str(e["id"])] = true
	if not GameState.start_case("res://data/cases/case04/case.json"):
		return _fail("case04 did not load")
	main.go("interlude")
	await _frames(3)
	main.current.skip()
	await _frames()
	if main.current.find_child("NextAct", true, false) == null:
		return _fail("interlude does not name the next act")
	var next_ready := Store.case_installed(Store.case_entry("case05"))
	var to_next := main.current.find_child("NextButton", true, false) as Button
	if to_next == null or (main.current.find_child("ComingNote", true, false) == null) == (not next_ready):
		return _fail("interlude should say the next case is coming only when it is not playable")
	await _shot("9_interlude")
	to_next.pressed.emit()
	await _frames()
	if main.current_name != ("briefing" if next_ready else "cases"):
		return _fail("interlude did not lead to the next case (or the case files)")
	# The title's main button now continues; with every installed case solved it opens the files.
	main.go("title")
	await _frames()
	if (main.current.find_child("StartButton", true, false) as Button).text != UiText.t("start"):
		return _fail("title should not offer to continue when no case is open")
	Settings.solved = saved_solved
	print("SMOKE OK (%d clues, %d attempts)" % [clues_found, attempts])
	# Let the verdict jingle finish so its stream is released before quitting.
	await get_tree().create_timer(1.2).timeout
	get_tree().quit(0)
