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
	if "--season" in OS.get_cmdline_user_args():
		_run_season.call_deferred()
	else:
		_run.call_deferred()


func _fail(msg: String) -> void:
	printerr("SMOKE FAIL: " + msg)
	get_tree().quit(1)


func _frames(n: int = 2) -> void:
	for i in n:
		await get_tree().process_frame


func _missing_picker_glyph(picker: OptionButton) -> String:
	var menu := picker.get_popup()
	var font := menu.get_theme_font("font")
	var bundled_faces := font.get_rids()
	var text_server := TextServerManager.get_primary_interface()
	for i in picker.item_count:
		var label := picker.get_item_text(i)
		var line := TextLine.new()
		line.add_string(label, font, menu.get_theme_font_size("font_size"), menu.get_item_language(i))
		for glyph in text_server.shaped_text_get_glyphs(line.get_rid()):
			# Korean translations use a zero-width word joiner to control wrapping.
			if label.unicode_at(glyph.start) == 0x2060:
				continue
			if glyph.index == 0 or not bundled_faces.has(glyph.font_rid):
				return label
	return ""


func _run_season() -> void:
	Settings.solved.clear()
	Settings.ranks.clear()
	Settings.tutorial_done = true
	Settings.report_tutorial_done = true
	Settings.review_asked = ["case01", "case02"]
	var smoke_id := OS.get_process_id()
	var progress_path := "user://season_smoke_progress_%d.cfg" % smoke_id
	GameState.save_path = progress_path
	GameState.photo_dir = "user://season_smoke_photos_%d" % smoke_id
	GameState.persist = true
	main.go("cases")
	await _frames()
	main.current.open_case("case01")
	for case_index in Store.cases.size():
		await _frames()
		var entry: Dictionary = Store.cases[case_index]
		var id := str(entry["id"])
		if main.current_name != "briefing" or GameState.case_id != id:
			return _fail("season did not reach briefing for " + id)
		if case_index + 1 < Store.cases.size() and Store.case_unlocked(Store.cases[case_index + 1]):
			return _fail("next case unlocked before solving " + id)
		main.current.find_child("GoButton", true, false).pressed.emit()
		await _frames()
		var inv = main.current
		if id in ["case09", "case10"] and Bgm.has_track("investigation_snow") and Bgm.current != "investigation_snow":
			return _fail("act 3 did not play the new investigation track")
		if id == "case10":
			var date_label := main.find_child("RecordingDate", true, false) as Label
			if date_label == null or date_label.text != "2027/03/14":
				return _fail("case10 recording date: " + (date_label.text if date_label else "missing"))
		var solution: Dictionary = GameState.case_data.raw["solution"]
		var report_clues := {}
		for qid in solution["evidence"]:
			for clue_id in solution["evidence"][qid].slice(0, 2):
				report_clues[clue_id] = true
		for clip in GameState.case_data.clips:
			for anomaly in clip.get("anomalies", []):
				if not report_clues.has(anomaly["clue"]):
					continue
				inv.select(str(clip["camera"]), int(clip["slot"]))
				if anomaly.get("requires_full_view", false):
					await inv.player.finished
				else:
					inv.player.pause()
					inv.player.seek((float(anomaly["start"]) + float(anomaly["end"])) * 0.5)
				inv._on_mark()
		if GameState.found_clues.size() != report_clues.size():
			return _fail("could not collect the report clues for " + id)
		if id == "case10":
			await _shot("case10-archive")
		main.go("report")
		await _frames()
		var report = main.current
		for qid in solution["answers"]:
			report.choose_answer(qid, solution["answers"][qid])
			var picks: Array = solution["evidence"][qid].slice(0, 2)
			for i in picks.size():
				report.set_evidence(qid, i, picks[i])
		if id == "case09":
			# Reload the case from disk with the half-finished screen closed.
			var draft := GameState.report_evidence.duplicate(true)
			if not GameState.start_case(str(entry["path"])):
				return _fail("case09 could not reload during resume test")
			if GameState.report_evidence != draft or not GameState.found_clues.has("gap_0222"):
				return _fail("case09 archive evidence or report draft was lost on reload")
			main.go("report")
			await _frames()
			report = main.current
		report._on_submit()
		await _frames()
		if main.current_name != "verdict" or GameState.last_verdict.get("result") != "correct":
			return _fail("report did not solve " + id + ": " + str(GameState.last_verdict.get("result")))
		if not Settings.solved.has(id):
			return _fail("solved case was not recorded: " + id)
		main.current.skip_recap()
		if id in ["case09", "case10"]:
			var expected_cue := "confession" if id == "case09" else "finale_epilogue"
			if Bgm.has_track(expected_cue):
				await get_tree().create_timer(0.7).timeout
				if Bgm.current != expected_cue:
					return _fail("solved " + id + " did not play " + expected_cue)
		if id == "case10":
			await _shot("finale-verdict")
		main.current.next_button.pressed.emit()
		await _frames()
		if id in ["case04", "case08"]:
			if main.current_name != "interlude":
				return _fail("missing act transition after " + id)
			if id == "case08" and Bgm.has_track("interlude_act3") and Bgm.current != "interlude_act3":
				return _fail("the act 3 interlude did not play its track")
			main.current.find_child("NextButton", true, false).pressed.emit()
		elif id == "case10":
			if main.current_name != "ending_montage" or main.current.find_child("SeasonComplete", true, false) != null:
				return _fail("the final verdict should open the montage before the completion screen")
			var footage := main.current.find_child("EndingFootage", true, false) as VideoStreamPlayer
			if footage == null or footage.stream == null or Bgm.current != "ending":
				return _fail("the ending montage did not load its footage and music")
			await get_tree().create_timer(4.25).timeout
			if main.current_name != "ending_montage" or not footage.is_playing():
				return _fail("the ending footage did not start after the opening line")
			await _shot("season-ending-montage")
			await get_tree().create_timer(22.7).timeout
			var credit := main.current.find_child("EndingCredit", true, false) as Control
			if credit == null or credit.modulate.a < 0.8 or not footage.is_playing():
				return _fail("the director credit did not appear over the final CCTV scene")
			await get_tree().create_timer(6.1).timeout
			var ending_title := main.current.find_child("EndingTitle", true, false) as Control
			if ending_title == null or ending_title.modulate.a < 0.8:
				return _fail("the montage did not show the title before the completion screen")
			await get_tree().create_timer(3.0).timeout
			var heading := main.current.find_child("SeasonComplete", true, false) as Label
			if main.current_name != "ending" or heading == null:
				return _fail("the montage did not lead to the season completion screen")
			if Bgm.current == "ending":
				return _fail("the completion screen restarted the montage music")
			if heading.get_line_count() != 1:
				return _fail("ending title wrapped unexpectedly")
			await _shot("season-ending")
			main.go("ending_montage")
			await _frames()
			main.current.find_child("SkipEnding", true, false).pressed.emit()
			await _frames()
			if main.current_name != "ending":
				return _fail("skipping the ending montage did not open the completion screen")
			main.current.find_child("FilesButton", true, false).pressed.emit()
	await _frames()
	if main.current_name != "cases" or Settings.solved.size() != 10 or not Store.next_open_case().is_empty():
		return _fail("completed season did not return to the files")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(progress_path))
	var photos := DirAccess.open(GameState.photo_dir)
	if photos != null and photos.get_files().is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.photo_dir))
	Bgm.stop(0.05)
	print("SEASON SMOKE OK (10 solved cases, archive resume, ending)")
	await get_tree().create_timer(2.0).timeout
	get_tree().quit(0)


func _pointer_button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	get_viewport().push_input(event, true)


func _swipe_up(point: Vector2) -> void:
	_pointer_button(point, true)
	for i in 4:
		var event := InputEventMouseMotion.new()
		event.relative = Vector2(0, -22)
		event.position = point + event.relative * (i + 1)
		event.global_position = event.position
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(event, true)
		await _frames(1)
	_pointer_button(point + Vector2(0, -88), false)
	await _frames(2)


func _tap_at(point: Vector2) -> void:
	_pointer_button(point, true)
	_pointer_button(point, false)
	await _frames()


func _shot(shot_name: String) -> void:
	if shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	# Let the screen-change veil clear so the shot shows the screen itself.
	while main._dark != null and main._dark.modulate.a > 0.02:
		await get_tree().process_frame
	# ...and any screen effect (file cover, REC, ...) is gone.
	while not get_tree().get_nodes_in_group("screen_transition").is_empty():
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots_dir)
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(shot_name + ".png"))


func _label_text(key: String) -> String:
	var label := UiKit.story_label(UiText.t(key), 28)
	var formatted := label.text
	label.free()
	return formatted


func _verdict_exposes_answers() -> bool:
	for node_name in ["PartialCount", "OffQuestion", "OffAdvice", "BadPicks", "AnswerButton", "AnswerBox"]:
		if main.current.find_child(node_name, true, false) != null:
			return true
	return false


func _run() -> void:
	await _frames()
	var first: String = main.current_name
	if first != ("title" if Settings.prologue_seen else "prologue"):
		return _fail("wrong first screen: " + first)
	# Prologue: plays on its own, can be skipped, and opens Case 1.
	if first == "title":
		main.go("cases")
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
	var accept_style: StyleBoxFlat = pro.start_button.get_theme_stylebox("normal")
	if accept_style.shadow_color.a <= 0.0:
		return _fail("accept button has no visible glow")
	await get_tree().create_timer(2.5).timeout
	await _shot("0c_prologue_end")
	pro._on_start_case()
	if not shots_dir.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shots_dir.path_join("0d_case_file.png"))
	await _frames()
	if main.current_name != "briefing" or GameState.case_id != "case01":
		return _fail("prologue did not open case01 briefing")
	var rank_rule := main.current.find_child("RankRule", true, false) as Label
	var rank_toggle := main.current.find_child("RankCriteria", true, false) as Button
	if rank_rule == null or rank_rule.visible or rank_toggle == null:
		return _fail("briefing rank criteria should start collapsed")
	rank_toggle.toggled.emit(true)
	if not rank_rule.visible:
		return _fail("rank criteria did not open")
	rank_toggle.toggled.emit(false)
	Settings.solved.clear()  # a fresh player: the title's main button opens the case files
	main.go("title")
	await _frames(3)
	await get_tree().create_timer(0.6).timeout
	await _shot("1_title")
	if main.current_name != "title":
		return _fail("title did not open")
	if main.current.find_child("PrologueButton", true, false) == null:
		return _fail("title lost the prologue replay button")
	var before_replay := GameState.case_data
	main.current.find_child("PrologueButton", true, false).pressed.emit()
	await _frames()
	var replay = main.current
	if main.current_name != "prologue" or replay.find_child("StartCaseButton", true, false) != null:
		return _fail("title replay offered to restart the case")
	replay._finish()
	var final_read_time := float(replay.text.get_total_character_count()) / 30.0 + 1.2
	await get_tree().create_timer(maxf(2.8, final_read_time) + 0.55).timeout
	if main.current_name != "title" or GameState.case_data != before_replay:
		return _fail("prologue did not return to the title with the current case intact")
	main.current.find_child("PrologueButton", true, false).pressed.emit()
	await _frames()
	main.current.find_child("SkipButton", true, false).pressed.emit()
	await _frames()
	if main.current_name != "title" or GameState.case_data != before_replay:
		return _fail("skipping the title replay did not return to the title")
	main.current._on_start()
	await _frames()
	if main.current_name != "cases":
		return _fail("start did not open the case list")
	await _shot("1b_cases")
	var case_scroll: ScrollContainer = main.current.find_children("*", "ScrollContainer", true, false)[0]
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
	await _swipe_up(locked.get_global_rect().get_center())
	if case_scroll.scroll_vertical <= 0 or main.current_name != "cases" \
			or main.current.find_child("FeedbackToast", false, false) != null:
		return _fail("swiping a case card did not scroll without triggering the card")
	case_scroll.scroll_vertical = 0
	await _frames()
	# Tapping a locked case says how to open it instead of doing nothing.
	main.current.open_case("case02")
	await _frames()
	var toast: PanelContainer = main.current.find_child("FeedbackToast", false, false)
	if main.current_name != "cases" or toast == null or not toast.visible:
		return _fail("locked case tap gave no feedback")
	await _shot("1c_locked_tap")
	Store.purchase_finished.emit(Store.NO_ADS, false, "test")
	await _frames()
	var toast_label := toast.get_child(0) as Label
	if toast_label.text != L10n.keep_tail(UiText.t("purchase_failed")):
		return _fail("purchase failure did not replace the previous toast")
	if toast.anchor_top <= 0.5 or toast.mouse_filter != Control.MOUSE_FILTER_IGNORE \
			or toast_label.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return _fail("toast position or input handling is wrong")
	var fading_toast: Tween = main.current._toast_timer
	fading_toast.pause()
	var hold_time := clampf(2.3 + UiText.t("purchase_failed").length() * 0.028, 2.6, 4.5)
	fading_toast.custom_step(hold_time + ScreenBase.TOAST_FADE_SECONDS * 0.5)
	if not toast.visible or toast.modulate.a <= 0.0 or toast.modulate.a >= 1.0:
		return _fail("toast did not fade before hiding")
	Store.purchase_finished.emit(Store.NO_ADS, false, "test")
	if not toast.visible or not is_equal_approx(toast.modulate.a, 1.0):
		return _fail("replacement toast was not fully opaque")
	await main.current._toast_timer.finished
	if toast.visible:
		return _fail("purchase failure toast did not dismiss")
	main.current.buy("noads")
	await _frames(3)
	if not Store.no_ads() or main.current.find_child("Buy_noads", true, false) != null:
		return _fail("debug purchase did not remove ads")
	Store.debug_reset()
	await _frames()
	# Options: text size and language switch rebuild the screen.
	main.go("options")
	await _frames()
	if main.current.find_child("PrologueButton", true, false) != null:
		return _fail("options still has a prologue replay button")
	if main.current.find_child("AcceptGlow", true, false) != null:
		return _fail("options still has the accept button glow toggle")
	var option_scroll: ScrollContainer = main.current.find_children("*", "ScrollContainer", true, false)[0]
	var volume_slider := main.current.find_child("BgmSlider", true, false) as HSlider
	option_scroll.ensure_control_visible(volume_slider)
	await _frames()
	var old_scroll := option_scroll.scroll_vertical
	var old_volume := Settings.bgm_volume
	await _swipe_up(volume_slider.get_global_rect().get_center())
	if option_scroll.scroll_vertical <= old_scroll or not is_equal_approx(Settings.bgm_volume, old_volume) \
			or not is_equal_approx(volume_slider.value, old_volume):
		return _fail("swiping over the volume slider did not scroll without changing volume")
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
	Store.debug_unlock(Store.NO_ADS)
	Settings.solved["case01"] = true
	Settings.ranks["case01"] = "S"
	GameState.found_clues.append("small_bag")
	main.current.find_child("ResetButton", true, false).pressed.emit()
	await _frames()
	var reset_dialog := main.current.find_child("ResetProgressDialog", true, false) as Control
	if reset_dialog == null or not Settings.solved.has("case01") or GameState.found_clues.is_empty():
		return _fail("opening the reset confirmation changed progress")
	await _shot("1e_reset_confirmation")
	reset_dialog.find_child("CancelReset", true, false).pressed.emit()
	await _frames()
	if is_instance_valid(reset_dialog) or not Settings.ranks.has("case01") or GameState.found_clues.is_empty():
		return _fail("canceling the reset changed progress")
	main.current.find_child("ResetButton", true, false).pressed.emit()
	await _frames()
	reset_dialog = main.current.find_child("ResetProgressDialog", true, false)
	reset_dialog.find_child("ConfirmReset", true, false).pressed.emit()
	await _frames()
	if is_instance_valid(reset_dialog) or not Settings.solved.is_empty() or not Settings.ranks.is_empty() \
			or not GameState.found_clues.is_empty() or not GameState.case_id.is_empty() \
			or not Store.no_ads() or Settings.text_size != 1:
		return _fail("confirmed reset did not clear case progress or preserve purchases and settings")
	Store.debug_reset()
	main.current.set_language("en")
	await _frames()
	if L10n.current() != "en" or main.current.find_child("BackButton", true, false).accessibility_name != "Back":
		return _fail("language option did not switch to English")
	var picker := main.current.find_child("LanguagePicker", true, false) as OptionButton
	if picker == null or picker.item_count != L10n.SUPPORTED.size() + 1:
		return _fail("language picker does not list all supported languages and Auto")
	var uncovered_label := _missing_picker_glyph(picker)
	if not uncovered_label.is_empty():
		return _fail("language picker used a missing or system glyph in " + uncovered_label)
	picker.item_selected.emit(1 + L10n.SUPPORTED.find("ar"))
	await _frames()
	if L10n.current() != "ar" or main.layout_direction != Control.LAYOUT_DIRECTION_RTL:
		return _fail("Arabic selection did not switch the game to RTL")
	picker = main.current.find_child("LanguagePicker", true, false) as OptionButton
	if picker.selected != 1 + L10n.SUPPORTED.find("ar"):
		return _fail("language picker lost the selected Arabic locale")
	if picker.language != "ar" or picker.get_theme_font("font") != picker.get_popup().get_theme_font("font"):
		return _fail("the selected Arabic label does not use the picker font and locale")
	await _shot("1e_options_ar")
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
	if main.current.get_node_or_null("TitleCard") == null \
			or not get_tree().get_nodes_in_group("screen_transition").is_empty():
		return _fail("briefing did not open directly on its title card")
	if not shots_dir.is_empty():
		var title_card: Node = main.current.get_node_or_null("TitleCard")
		if title_card:
			await title_card.tree_exited
	await _shot("2_briefing")
	var briefing_back := main.current.find_child("BackButton", true, false) as Button
	if briefing_back == null or briefing_back.icon == null or not briefing_back.text.is_empty():
		return _fail("briefing has no icon-only back button")
	briefing_back.pressed.emit()
	await _frames()
	if main.current_name != "cases":
		return _fail("briefing back did not return to the case list")
	main.current.open_case("case01")
	await _frames()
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
	var empty_submit := main.current.find_child("SubmitButton", true, false) as Button
	if empty_submit == null or empty_submit.disabled:
		return _fail("an incomplete report must let the player ask how to submit")
	empty_submit.pressed.emit()
	var empty_feedback := main.current.find_child("FeedbackToast", false, false) as PanelContainer
	if empty_feedback == null or (empty_feedback.get_child(0) as Label).text != L10n.keep_tail(UiText.t("need_evidence")) \
			or GameState.attempts != 0 or main.current_name != "report":
		return _fail("empty submission did not explain how to collect evidence")
	await _shot("4b_report_empty")
	main.go("investigation")
	await _frames(3)
	var inv = main.current

	# Placeholder playback must advance on its own.
	await get_tree().create_timer(0.5).timeout
	if inv.player.get_time() <= 0.0:
		return _fail("placeholder clip does not play")
	var opening_clip := str(inv.current_clip().get("id", ""))
	if GameState.completed_clips.has(opening_clip):
		return _fail("opening a clip was counted as watching it")
	await inv.player.finished
	await _frames()
	if not GameState.completed_clips.has(opening_clip):
		return _fail("playing footage from its start to its end did not mark it as watched")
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
	inv.player.seek(float(first_a["end"]) + 0.2)
	await _frames(3)
	if inv.guide_step != "rewind":
		return _fail("guide did not offer rewind after the moment was missed")
	inv.player.seek((float(first_a["start"]) + float(first_a["end"])) / 2.0)
	await _frames(3)
	if inv.guide_step != "mark":
		return _fail("rewinding did not return to the mark prompt")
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
	# The walkthrough continues when the player actually opens and uses the report.
	Settings.report_tutorial_done = false
	main.go("report")
	await _frames()
	var guided_slot := main.current.find_child("TutorialEvidenceSlot", true, false) as Button
	if guided_slot == null or guided_slot.disabled:
		return _fail("first report did not highlight an available evidence slot")
	if main.current._submission_feedback() != (UiText.t("submit_find_more") % 1):
		return _fail("one-clue report did not say how many more clues to find")
	var draft_before_picker := GameState.report_evidence.duplicate(true)
	await _shot("4d_report_tutorial")
	guided_slot.pressed.emit()
	await _frames()
	await _tap_at(Vector2(8, 8))
	if main.current.find_child("EvidenceGrid", true, false) != null or Settings.report_tutorial_done:
		return _fail("closing the picker completed the report tutorial")
	guided_slot.pressed.emit()
	await _frames()
	var tutorial_confirm := main.current.find_child("ConfirmEvidence", true, false) as Button
	if tutorial_confirm == null or not tutorial_confirm.disabled:
		return _fail("evidence confirmation was enabled with no photos")
	var collection_notice := main.current.find_child("EvidencePickFeedback", true, false) as Label
	await _tap_at(tutorial_confirm.get_global_rect().get_center())
	if collection_notice == null or collection_notice.text != L10n.keep_tail(UiText.t("evidence_collect_more") % 1):
		return _fail("picker footer did not explain that another clue must be found")
	var tutorial_card := main.current.find_child("Pick_" + GameState.found_clues[0], true, false) as Button
	if tutorial_card == null:
		return _fail("collected evidence missing from the first report picker")
	tutorial_card.pressed.emit()
	if Settings.report_tutorial_done:
		return _fail("selecting a photo before confirmation completed the tutorial")
	if not tutorial_confirm.disabled:
		return _fail("evidence confirmation was enabled with one photo")
	await _tap_at(tutorial_confirm.get_global_rect().get_center())
	if collection_notice.text != L10n.keep_tail(UiText.t("evidence_collect_more") % 1) \
			or main.current.find_child("EvidenceGrid", true, false) == null \
			or Settings.report_tutorial_done or GameState.report_evidence != draft_before_picker:
		return _fail("one-photo confirmation tap did not keep the picker open and prompt for one photo")
	main.go("investigation")
	await _frames()
	inv = main.current
	inv.select("C3", 3)
	inv.player.pause()
	inv.player.seek(4.2)
	inv._on_mark()
	main.go("report")
	await _frames()
	main.current.open_picker("what")
	for id in GameState.found_clues:
		main.current.pick(id)
	var ready_confirm := main.current.find_child("ConfirmEvidence", true, false) as Button
	if ready_confirm == null or ready_confirm.disabled:
		return _fail("evidence confirmation was disabled with both photos")
	ready_confirm.pressed.emit()
	if not Settings.report_tutorial_done or (GameState.report_evidence.get("what", []) as Array).size() != 2:
		return _fail("two-photo confirmation did not save evidence and complete the tutorial")
	GameState.report_evidence.clear()
	main.go("investigation")
	await _frames()
	inv = main.current

	# Hint button: no ad plugin here, so the debug stand-in rewards at once. It stars the clue's
	# camera and time slot and can jump straight to that clip.
	var hint_clue := GameState.next_hint_clue()
	if hint_clue == "":
		return _fail("no hint available at the start")
	inv._on_hint_ad("skipped", hint_clue)
	inv._on_hint_ad("unavailable", hint_clue)
	if not GameState.hint_clips.is_empty() or not GameState.hinted_clues.is_empty():
		return _fail("an unfinished or unavailable ad revealed a clue")
	inv.open_hint()
	await _frames()
	await _shot("3g_hint_offer")
	var hint_go: Button = inv.find_child("HintGoButton", true, false)
	if hint_go == null or hint_go.text != UiText.t("hint_watch_ad"):
		return _fail("free investigation hint did not offer a rewarded ad")
	var hint_close := inv.find_child("CloseHint", true, false) as Button
	if hint_close == null or hint_close.get_global_rect().end.y > hint_go.get_global_rect().position.y:
		return _fail("hint close button is not in the header")
	hint_close.pressed.emit()
	await _frames()
	if is_instance_valid(inv._hint):
		return _fail("hint header close button did not dismiss the popup")
	inv.open_hint()
	await _frames()
	hint_go = inv.find_child("HintGoButton", true, false) as Button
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
	Store.debug_unlock(Store.NO_ADS)
	var ad_requests := Analytics.recent.filter(func(e): return e["name"] == "hint_requested").size()
	for i in 2:
		var paid_clue := GameState.next_hint_clue()
		inv.open_hint()
		await _frames()
		var paid_hint := inv.find_child("HintGoButton", true, false) as Button
		if paid_clue == "" or paid_hint == null or paid_hint.text != UiText.t("hint_show"):
			return _fail("paid investigation hint required an ad")
		paid_hint.pressed.emit()
		await _frames()
		if not GameState.hinted_clues.has(paid_clue):
			return _fail("paid player did not receive a new hint")
	if Analytics.recent.filter(func(e): return e["name"] == "hint_requested").size() != ad_requests:
		return _fail("paid hints requested a video ad")
	var continued := [false]
	Ads.show_after_case(func(): continued[0] = true)
	if not continued[0] or Analytics.last("interstitial_skipped").get("params", {}).get("reason") != "no_ads":
		return _fail("paid player's automatic ad was not skipped")
	inv._close_hint()
	Store.debug_reset()
	GameState.hint_clips.clear()

	# Visit every clip and mark once.
	var c: CaseData = GameState.case_data
	for cam in c.cameras:
		for s in c.slots.size():
			var previous_photo: PanelContainer = inv._flying_photo
			inv.select(str(cam["id"]), s)
			if is_instance_valid(previous_photo) and previous_photo.visible:
				return _fail("the previous evidence photo covered the newly selected clip")
			await _frames(1)
			var anomalies: Array = inv.current_clip().get("anomalies", [])
			if not anomalies.is_empty():
				inv.player.seek(float(anomalies[0].get("start", 0.0)) + 0.1)
			var before := GameState.found_clues.size()
			inv._on_mark()
			if GameState.found_clues.size() > before and L10n.current() == "ko":
				if inv._mark_btn.text.replace("\u2060", "") != "증거를 기록" or not inv._toast_label.text.begins_with(L10n.keep_words("기록: ")):
					return _fail("Korean evidence button or record confirmation uses the old wording")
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
	inv.player.pause()
	inv.player.seek(3.0)
	var rewind := inv.find_child("RewindOneSecond", true, false) as Button
	var forward := inv.find_child("ForwardOneSecond", true, false) as Button
	await _tap_at(rewind.get_global_rect().get_center())
	if not is_equal_approx(inv.player.get_time(), 2.0):
		return _fail("rewind did not move paused footage back by one second")
	await _tap_at(forward.get_global_rect().get_center())
	if not is_equal_approx(inv.player.get_time(), 3.0):
		return _fail("forward did not move paused footage ahead by one second")

	# Evidence card detail jumps to its clip at the marked time.
	inv.show_clue_detail("courier_stairs")
	await _frames()
	var detail_panel: Control = inv._detail.get_child(1).get_child(0)
	await _tap_at(detail_panel.get_global_rect().position + Vector2(8, 8))
	if not is_instance_valid(inv._detail):
		return _fail("tapping inside the evidence panel closed it")
	var report_button := inv.find_child("ReportButton", true, false) as Button
	var behind := report_button.get_global_rect().get_center()
	await _swipe_up(behind)
	if not is_instance_valid(inv._detail):
		return _fail("swiping the backdrop dismissed the evidence panel")
	await _tap_at(behind)
	if is_instance_valid(inv._detail) or main.current_name != "investigation":
		return _fail("backdrop tap did not dismiss evidence or reached the report button")
	inv.show_clue_detail("courier_stairs")
	await _frames()
	await _shot("3b_clue_detail")
	var detail_close := inv._detail.find_child("CloseClueDetail", true, false) as Button
	detail_panel = inv._detail.get_child(1).get_child(0)
	if detail_close == null or absf(detail_close.get_global_rect().get_center().x \
			- detail_panel.get_global_rect().get_center().x) > 1.0:
		return _fail("clue detail close button is not centered")
	await _tap_at(detail_close.get_global_rect().get_center())
	if is_instance_valid(inv._detail):
		return _fail("centered close button did not dismiss the clue detail")
	inv.show_clue_detail("courier_stairs")
	await _frames()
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
	await _tap_at(Vector2(8, 8))
	if is_instance_valid(inv._menu) or not inv.player.is_playing():
		return _fail("closing the investigation menu from outside did not resume playback")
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
	if inv._count_box.text != str(had) or inv.find_child("AllFound", true, false).visible:
		return _fail("evidence counter tells more than how many were logged")
	if had == GameState.case_data.clues.size():
		await _shot("3e_all_found")

	# First-run tutorial pages through and is remembered.
	var board_scroll: ScrollContainer = inv._board_scroll
	var board_card: Control = inv._board.get_child(0)
	var visible_card := board_card.get_global_rect().intersection(board_scroll.get_global_rect())
	await _swipe_up(visible_card.get_center())
	if board_scroll.scroll_vertical <= 0 or is_instance_valid(inv._detail):
		return _fail("evidence swipe: y=%d, detail=%s, board=%s, card=%s, viewport=%s" % [
			board_scroll.scroll_vertical, is_instance_valid(inv._detail), board_scroll.get_global_rect(),
			visible_card, get_viewport().get_visible_rect()])
	inv._count_box.pressed.emit()
	await _frames()
	var compare: Control = inv.find_child("EvidencePanel", true, false)
	if compare == null or compare.find_children("Evidence_*", "Button", true, false).size() != had:
		return _fail("expanded evidence board is missing recorded photos")
	await _shot("3i_evidence_comparison")
	var compared_card := compare.find_child("Evidence_courier_stairs", true, false) as Button
	compared_card.pressed.emit()
	await _frames()
	await _tap_at(Vector2(8, 8))
	if is_instance_valid(inv._detail) or not is_instance_valid(inv._evidence_panel):
		return _fail("dismissing evidence details did not return to the expanded list")
	await _tap_at(Vector2(8, 8))
	if is_instance_valid(inv._evidence_panel):
		return _fail("expanded evidence board did not dismiss")
	inv._show_tutorial()
	await _frames()
	await _shot("3c_tutorial")
	inv._tutorial.queue_free()

	# Wrong report -> hints -> back to investigation.
	inv.select("C1", 4)
	inv.player.pause()
	inv.player.seek(inv.player.get_length())
	inv._on_mark()
	if inv._toast_label.text != _label_text("mark_rewind_end"):
		return _fail("a late mark at the end of the clip does not suggest rewinding")
	main.go("report")
	await _frames()
	var rep = main.current
	rep.fill({"what": "abducted"}, {"what": ["bigger_bag"]})
	if rep._submission_feedback() != UiText.t("submit_missing_both"):
		return _fail("incomplete report did not explain that answers and photos are missing")
	await _frames()
	var chosen_btn: Button = rep._answer_buttons["what"]["abducted"]
	var other_btn: Button = rep._answer_buttons["what"]["left"]
	if not chosen_btn.button_pressed or other_btn.button_pressed \
			or chosen_btn.get_theme_color("font_color") != UiKit.ACCENT:
		return _fail("chosen answer is not marked")
	if shots_dir != "":
		await get_tree().create_timer(0.6).timeout
	await _shot("4a_report_partial")
	# Select multiple photos in the same grid; the draft changes only on confirmation.
	rep.open_picker("what")
	await _frames()
	var grid = rep.find_child("EvidenceGrid", true, false)
	if grid == null:
		return _fail("evidence grid did not open")
	var picker_guide := grid.find_child("EvidencePickerGuide", true, false) as Label
	if picker_guide.text != L10n.keep_tail(UiText.t("choose_evidence_count") % 2):
		return _fail("evidence picker did not explain how many photos to select")
	var answer_context := grid.find_child("EvidenceAnswerContext", true, false) as Label
	if answer_context == null or answer_context.text != L10n.keep_tail(UiText.t("selected_answer") % chosen_btn.text):
		return _fail("evidence picker did not show the selected answer")
	var used_card: Button = grid.find_child("Pick_bigger_bag", true, false)
	var free_card: Button = grid.find_child("Pick_small_bag", true, false)
	if used_card == null or not used_card.button_pressed or free_card == null or free_card.button_pressed:
		return _fail("evidence picker did not preselect the saved photo")
	var partial_confirm := grid.find_child("ConfirmEvidence", true, false) as Button
	if partial_confirm == null or not partial_confirm.disabled:
		return _fail("an incomplete saved pair was allowed to confirm")
	var footer_notice := grid.find_child("EvidencePickFeedback", true, false) as Label
	var picker_scroll := grid.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	await _tap_at(partial_confirm.get_global_rect().get_center())
	if footer_notice == null or footer_notice.text != L10n.keep_tail(UiText.t("evidence_pick_more") % 1) \
			or footer_notice.get_global_rect().position.y < picker_scroll.get_global_rect().end.y:
		return _fail("picker footer did not prompt for the missing photo below the grid")
	if shots_dir != "":
		await get_tree().create_timer(0.4).timeout
	await _shot("4c_report_grid")
	free_card.pressed.emit()
	await _frames()
	if not is_instance_valid(grid) or rep._evidence["what"] != ["bigger_bag", ""]:
		return _fail("a pending selection closed the picker or changed the draft")
	var picks_count := grid.find_child("EvidencePickCount", true, false) as Label
	if picks_count.text != UiText.t("evidence_pick_count") % [2, 2] or not footer_notice.text.is_empty() or partial_confirm.disabled:
		return _fail("selecting both photos did not clear the guidance and enable confirmation")
	var inspect := grid.find_child("Inspect_small_bag", true, false) as Button
	picker_scroll.ensure_control_visible(inspect)
	await _frames(4)
	var picker_position := picker_scroll.scroll_vertical
	await _tap_at(inspect.get_global_rect().get_center())
	var still := rep.find_child("EvidenceStill", true, false) as TextureRect
	if still == null or still.texture == null or rep._pending_evidence != ["bigger_bag", "small_bag"]:
		return _fail("enlarging a photo changed the picker selection or showed no photo")
	await _shot("4f_evidence_still")
	rep.find_child("PlayEvidenceExcerpt", true, false).pressed.emit()
	if still.visible or not rep._preview_player.is_playing():
		return _fail("playing from the photo preview did not open the original clip")
	var show_photo := rep.find_child("ShowSavedPhoto", true, false) as Button
	if show_photo.disabled:
		return _fail("there was no way back to the saved photo during playback")
	show_photo.pressed.emit()
	if not still.visible or rep._preview_player.is_playing() or not show_photo.disabled:
		return _fail("returning to the photo did not pause playback and restore the image")
	await _tap_at(Vector2(8, 8))
	if is_instance_valid(rep._preview) or picker_scroll.scroll_vertical != picker_position \
			or rep._pending_evidence != ["bigger_bag", "small_bag"]:
		return _fail("closing the photo preview did not preserve the picker")
	rep.pick("door_closing")
	if rep._pending_evidence != ["bigger_bag", "small_bag"] or footer_notice.text != _label_text("evidence_pick_limit"):
		return _fail("the picker accepted a third photo")
	rep._picked_buttons[1].pressed.emit()
	var confirm_pick := rep.find_child("ConfirmEvidence", true, false) as Button
	if free_card.button_pressed or rep._pending_evidence != ["bigger_bag"] or not confirm_pick.disabled \
			or footer_notice.text != L10n.keep_tail(UiText.t("evidence_pick_more") % 1):
		return _fail("removing a photo from the selected row did not update the grid")
	free_card.pressed.emit()
	rep.find_child("ConfirmEvidence", true, false).pressed.emit()
	await _frames()
	if rep.find_child("EvidenceGrid", true, false) != null or rep._evidence["what"] != ["bigger_bag", "small_bag"]:
		return _fail("picking from the grid did not fill the slot")
	# Closing an edit discards pending changes, and a preview stays on the report.
	rep.open_picker("what")
	await _frames()
	rep.pick("bigger_bag")
	rep.close_picker()
	await _frames()
	if rep._evidence["what"] != ["bigger_bag", "small_bag"]:
		return _fail("closing an evidence edit cleared a saved photo")
	var slot: Button = rep._slots["what"][0]
	var preview_button := slot.get_parent().get_node("Filled/Details/Preview") as Button
	var photo := slot.get_parent().get_node("Filled/Pic") as TextureRect
	if preview_button.get_global_rect().position.y < photo.get_global_rect().end.y:
		return _fail("evidence playback control overlaps the photo")
	await _tap_at(preview_button.get_global_rect().get_center())
	if rep.find_child("EvidencePreview", true, false) == null or is_instance_valid(rep._picker):
		return _fail("preview tap did not play footage independently of the picker")
	await _shot("4e_evidence_preview")
	await _tap_at(Vector2(8, 8))
	if is_instance_valid(rep._preview) or rep._evidence["what"] != ["bigger_bag", "small_bag"]:
		return _fail("closing the preview changed the report")
	var stamps := PackedStringArray()
	for report_slot: Button in rep._slots["what"]:
		var stamp := report_slot.get_parent().get_node("Filled/Details/Caption/RecordedTimestamp") as Label
		if not stamp.is_visible_in_tree() or stamp.get_global_rect().end.y > report_slot.get_global_rect().end.y:
			return _fail("evidence timestamp is not visible inside its photo card")
		stamps.append(stamp.text)
	if not stamps[0].begins_with("2027/01/11\n02:30:") or not stamps[1].begins_with("2027/01/10\n22:10:"):
		return _fail("evidence photo cards do not show their respective CCTV dates and times")
	await _shot("4g_report_timestamps")
	rep.open_picker("when")
	await _frames()
	var reuse := rep.find_child("ReuseEvidence", true, false) as Button
	if reuse == null:
		return _fail("the next question cannot reuse the previous evidence pair")
	reuse.pressed.emit()
	if rep._pending_evidence != ["bigger_bag", "small_bag"] or rep._evidence["when"] != ["", ""]:
		return _fail("reusing photos altered the report before confirmation")
	rep.close_picker()
	await _frames()
	main.current.fill({"what": "abducted", "when": "t0400", "box": "courier_took", "courier": "resident"},
		{"what": ["bigger_bag", "small_bag"], "when": ["white_sneakers", "door_closing"],
		"box": ["box_gone", "no_label_box"], "courier": ["courier_return", "no_label_box"]})
	await _shot("4_report")
	if main.current._submit.disabled:
		return _fail("submit disabled after filling report")
	rep.set_evidence("what", 1, "")
	if rep._submission_feedback() != UiText.t("submit_missing_evidence"):
		return _fail("report with all answers did not identify the empty evidence slot")
	rep.set_evidence("what", 1, "small_bag")
	rep._answers["what"] = ""
	if rep._submission_feedback() != UiText.t("submit_missing_answers"):
		return _fail("report with full evidence did not identify the missing answer")
	rep.choose_answer("what", "abducted")
	rep._submit.pressed.emit()
	await _frames()
	if main.current_name != "verdict" or GameState.last_verdict.get("result") != "wrong":
		return _fail("wrong report not judged wrong")
	var submit_overlay := main.get_node_or_null("Transition_submit")
	if submit_overlay == null or main.current._result_announced:
		return _fail("wrong verdict announced during the judging transition")
	await submit_overlay.tree_exited
	if not main.current._result_announced:
		return _fail("wrong verdict was not announced when the transition cleared")
	var wrong_hint := main.current.find_child("VerdictHint", true, false) as Button
	if wrong_hint == null or not GameState.hint_clips.is_empty() \
			or main.current.find_child("StarClip", true, false) != null:
		return _fail("the wrong verdict showed hint clips before a rewarded ad")
	await _shot("5_verdict_wrong")
	wrong_hint.pressed.emit()
	await _frames()
	if not GameState.verdict_revealed or GameState.hint_clips.is_empty() \
			or main.current.find_child("StarClip", true, false) == null:
		return _fail("the ad did not reveal the wrong-verdict hints")

	var wrong_title := main.current.find_child("VerdictTitle", true, false) as Label
	if wrong_title == null or wrong_title.text != _label_text("verdict_conclusion_title"):
		return _fail("a report with no correct conclusions did not get the conclusion review heading")
	var saved_answers := GameState.report_answers.duplicate()
	var saved_evidence := GameState.report_evidence.duplicate(true)
	main.current.next_button.pressed.emit()
	await _frames()
	if main.current_name != "investigation":
		return _fail("review footage did not return to the investigation")
	main.current.find_child("ReportButton", true, false).pressed.emit()
	await _frames()
	if GameState.report_answers != saved_answers or GameState.report_evidence != saved_evidence:
		return _fail("reviewing footage changed the report draft")
	var draft_scroll := main.current.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	var draft_question := main.current.find_child("Question_when", true, false) as Control
	var draft_offset := roundi(draft_question.position.y) + 45
	draft_scroll.scroll_vertical = draft_offset
	main.current.find_child("BackButton", true, false).pressed.emit()
	await _frames(3)
	if main.current_name != "investigation":
		return _fail("report back button did not return to investigation")
	main.current.find_child("ReportButton", true, false).pressed.emit()
	await _frames(5)
	var restored_scroll := main.current.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	if restored_scroll.scroll_vertical != draft_offset or not main.current.is_picker_chosen("when"):
		return _fail("returning to the report moved the draft away from its saved reading position")
	# Correct conclusions with a weak photo get general evidence feedback.
	main.current.fill({"what": "left", "when": "t0310", "box": "resident_took", "courier": "third_party"},
		{"box": ["box_gone", "small_bag"]})
	main.current._submit.pressed.emit()
	await _frames()
	submit_overlay = main.get_node_or_null("Transition_submit")
	if submit_overlay == null or main.current._result_announced:
		return _fail("weak-evidence verdict announced during the judging transition")
	await submit_overlay.tree_exited
	if not main.current._result_announced:
		return _fail("weak-evidence verdict was not announced when the transition cleared")
	var evidence_title := main.current.find_child("VerdictTitle", true, false) as Label
	if (GameState.last_verdict.get("result") != "partial_evidence" or evidence_title == null
			or evidence_title.text != _label_text("verdict_evidence_title") or _verdict_exposes_answers()):
		return _fail("the evidence verdict exposed details or showed the wrong heading")
	var focused_review := main.current.find_child("ReviewQuestion_box", true, false) as Button
	if focused_review == null or main.current.find_child("ReviewQuestion_when", true, false) != null:
		return _fail("review actions did not point exclusively to the weak question")
	var review_topic: String = GameState.case_data.raw["report"]["questions"][2]["topic"]
	var review_label := UiText.t("review_question") % [3, review_topic] + "\n" + UiText.t("review_evidence")
	if focused_review.text != review_label:
		return _fail("review action did not identify the question topic and evidence issue")
	focused_review.pressed.emit()
	await _frames(5)
	if (main.current_name != "report" or GameState.report_scroll.get("question") != "box"
			or main.current._evidence["box"] != ["box_gone", "small_bag"]
			or main.current._answers["box"] != "resident_took"):
		return _fail("focused review did not restore the selected question and its draft")
	main.go("verdict")
	await _frames()
	GameState.report_scroll = {"question": "", "offset": draft_offset}
	var review_report := main.current.find_child("ReviewReportButton", true, false) as Button
	if review_report == null:
		return _fail("the verdict has no review report action")
	review_report.pressed.emit()
	await _frames(5)
	var review_scroll: ScrollContainer = main.current.find_children("*", "ScrollContainer", true, false)[0]
	if (main.current_name != "report" or review_scroll.scroll_vertical != draft_offset
			or main.current._evidence["box"] != ["box_gone", "small_bag"]
			or main.current.find_child("Bad", true, false) != null):
		return _fail("review report did not restore the draft privately at its saved position")
	main.current.set_evidence("box", 1, "no_label_box")
	# A wrong time alone shows general partial feedback.
	main.current.fill({"what": "left", "when": "t0400"}, {})
	main.current._on_submit()
	await _frames()
	if GameState.last_verdict.get("result") != "partial":
		return _fail("wrong time judged %s" % GameState.last_verdict.get("result"))
	var pv = main.current
	submit_overlay = main.get_node_or_null("Transition_submit")
	if submit_overlay == null or pv._result_announced:
		return _fail("partial verdict announced during the judging transition")
	await submit_overlay.tree_exited
	if not pv._result_announced:
		return _fail("partial verdict was not announced when the transition cleared")
	var partial_title := pv.find_child("VerdictTitle", true, false) as Label
	var initial_feedback := pv.find_child("VerdictFeedback", true, false) as Label
	if (partial_title == null or partial_title.text != _label_text("verdict_partial_title")
			or initial_feedback == null or initial_feedback.text != _label_text("verdict_partial_body")
			or _verdict_exposes_answers() or pv.find_child("StarClip", true, false) != null
			or pv.find_child("VerdictHint", true, false) == null):
		return _fail("first partial verdict tells too much or too little")
	var expected_feedback := initial_feedback.text
	await _shot("5b_verdict_partial")
	pv._on_hint_ad_result("skipped")
	pv._on_hint_ad_result("unavailable")
	if GameState.verdict_revealed or pv.find_child("StarClip", true, false) != null:
		return _fail("a failed or skipped ad revealed the verdict hints")
	pv.find_child("VerdictHint", true, false).pressed.emit()
	await _frames()
	if (pv.find_child("StarClip", true, false) == null or pv.find_child("VerdictHint", true, false) != null
			or GameState.hint_clips.is_empty() or _verdict_exposes_answers()):
		return _fail("the rewarded verdict hint did not stay limited to footage")
	var hint_toast := pv.find_child("FeedbackToast", true, false) as Control
	if hint_toast != null and hint_toast.visible:
		return _fail("the rewarded hint kept showing an earlier ad failure")
	await _shot("5c_verdict_revealed")
	if not GameState.hint_segments.has("13"):
		return _fail("the ★ clip has no marked part to watch")
	# Resubmitting the same draft past the old reveal threshold keeps the same feedback.
	for i in 3:
		pv.find_child("ReviewReportButton", true, false).pressed.emit()
		await _frames()
		main.current._on_submit()
		await _frames()
		submit_overlay = main.get_node_or_null("Transition_submit")
		if submit_overlay == null:
			return _fail("resubmitting the report did not produce a verdict")
		await submit_overlay.tree_exited
		pv = main.current
		var repeat_feedback := pv.find_child("VerdictFeedback", true, false) as Label
		if (repeat_feedback == null or repeat_feedback.text != expected_feedback or _verdict_exposes_answers()
				or pv.find_child("StarClip", true, false) != null or GameState.verdict_revealed):
			return _fail("repeated reports exposed details before an explicit hint")
		if i == 1:
			Store.debug_unlock(Store.NO_ADS)
	ad_requests = Analytics.recent.filter(func(e): return e["name"] == "hint_requested").size()
	var paid_verdict := pv.find_child("VerdictHint", true, false) as Button
	if paid_verdict == null or paid_verdict.text != UiText.t("hint_show"):
		return _fail("paid verdict hint still requires an ad")
	paid_verdict.pressed.emit()
	await _frames()
	if (not GameState.verdict_revealed or pv.find_child("StarClip", true, false) == null
			or _verdict_exposes_answers() or GameState.report_answers.get("when") != "t0400"):
		return _fail("paid verdict hint did not stay limited to footage or altered the draft")
	if Analytics.recent.filter(func(e): return e["name"] == "hint_requested").size() != ad_requests:
		return _fail("paid verdict requested an ad")
	Store.debug_reset()
	pv.find_child("ReviewReportButton", true, false).pressed.emit()
	await _frames()
	main.current.fill({"what": "left", "when": "t0310"}, {})
	main.current._on_submit()
	if not Settings.solved.has("case01") or not Settings.ranks.has("case01"):
		return _fail("completion was not recorded during report submission")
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
	var rank_summary := verdict.find_child("RankSummary", true, false) as PanelContainer
	var verdict_rule := verdict.find_child("VerdictRankRule", true, false) as Label
	if rank_summary == null or verdict_rule == null or not rank_summary.is_ancestor_of(verdict_rule):
		return _fail("verdict rank criteria were not grouped with the rank details")
	if (verdict_rule.get_global_rect().position.x - rank_summary.get_global_rect().position.x < 12.0
			or rank_summary.get_global_rect().end.y - verdict_rule.get_global_rect().end.y < 12.0):
		return _fail("verdict rank criteria touches the card edges")
	if verdict.next_case().get("id", "") != "case02":
		return _fail("no next case after case01")
	if not Store.case_unlocked(verdict.next_case()):
		return _fail("case02 not unlocked after solving case01")
	submit_overlay = main.get_node_or_null("Transition_submit")
	if submit_overlay == null or verdict._result_announced:
		return _fail("correct verdict announced during the judging transition")
	await submit_overlay.tree_exited
	if verdict._result_announced:
		return _fail("correct verdict announced before the recap stamp")
	if shots_dir != "" and DisplayServer.get_name() != "headless":
		await get_tree().create_timer(verdict.recap_clues().size() * 1.1 + 1.0).timeout
		if not verdict._result_announced:
			return _fail("the recap stamp did not announce the correct verdict")
		await _shot("6a_recap_stamp")
	verdict.skip_recap()
	await get_tree().create_timer(0.7).timeout
	if not verdict._result_announced:
		return _fail("skipping the recap did not announce the correct verdict")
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
	var verdict_scroll := verdict.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	verdict_scroll.ensure_control_visible(rec_btn)
	await _frames()
	var scroll_bounds := verdict_scroll.get_global_rect()
	var bar := verdict_scroll.get_v_scroll_bar()
	var content_right := bar.get_global_rect().position.x if bar.visible else scroll_bounds.end.x
	var rec_bounds := rec_btn.get_global_rect()
	var style := rec_btn.get_theme_stylebox("normal") as StyleBoxFlat
	var edge_room := absf(style.skew.x) * rec_bounds.size.y + style.shadow_size + 1.0
	if rec_bounds.position.x - scroll_bounds.position.x < edge_room or content_right - rec_bounds.end.x < edge_room:
		return _fail("reconstruction button's angled edges or glow extend into the scroll boundary")
	var solved_count := Analytics.recent.filter(func(e): return e["name"] == "case_solved").size()
	await _tap_at(rec_bounds.get_center())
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
	if main.current._result_announced:
		return _fail("returning from the reconstruction replayed the result sound")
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
	var solved_card := main.current.find_child("Card_case01", true, false) as PanelContainer
	var open_card := main.current.find_child("Card_case02", true, false) as PanelContainer
	var solved_style := solved_card.get_theme_stylebox("panel") as StyleBoxFlat
	var open_style := open_card.get_theme_stylebox("panel") as StyleBoxFlat
	if solved_style.bg_color == open_style.bg_color or solved_style.border_color == open_style.border_color:
		return _fail("solved case card is not distinguished from an open case")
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
	if L10n.current() == "ko":
		main.go("investigation")
		await _frames()
		var buttons: Array[Button] = main.current._slot_buttons
		if not buttons[2].text.replace("\u2060", "").begins_with("다음 날 10:00") \
			or not buttons[3].text.replace("\u2060", "").begins_with("다음 날 23:50"):
			return _fail("case04 next-day buttons should be in Korean")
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
	# The title can open Case 07 directly, but the briefing back button leads to the files.
	var case07 := Store.case_entry("case07")
	if Store.case_installed(case07):
		Settings.solved.erase("case07")
		main.go("title")
		await _frames()
		var resume := main.current.find_child("StartButton", true, false) as Button
		if resume == null or resume.text != UiText.t("continue_case") % str(case07["number"]):
			return _fail("the title did not offer to continue Case 07")
		var title_scroll := main.current.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
		var resume_style := resume.get_theme_stylebox("normal") as StyleBoxFlat
		var clearance := absf(resume_style.skew.x) * resume.size.y + resume_style.shadow_size + 1.0
		var painted := resume.get_global_rect().grow(clearance)
		var clip := title_scroll.get_global_rect()
		if painted.position.x < clip.position.x or painted.end.x > clip.end.x:
			return _fail("the title scroll clips the Continue button's sides")
		await _shot("9b_title_continue_case07")
		resume.pressed.emit()
		await _frames()
		if main.current_name != "briefing" or GameState.case_id != "case07":
			return _fail("Continue did not open the Case 07 briefing")
		main.current.find_child("BackButton", true, false).pressed.emit()
		await _frames()
		if main.current_name != "cases" or main.current.find_child("Card_case07", true, false) == null:
			return _fail("back from the resumed briefing did not open the case files")
		GameState.mark(GameState.case_data.clip_by_id("09"), 4.0)
		main.go("report")
		await _frames(3)
		var call_panel := main.current.find_child("Question_call", true, false) as PanelContainer
		var call_slot := call_panel.find_child("Slot_call_0", true, false) as Button
		var inactive_slot := call_panel.find_child("InactiveEvidenceSlot", true, false) as Button
		if call_slot == null or call_slot.disabled or inactive_slot == null or not inactive_slot.disabled \
				or inactive_slot.focus_mode != Control.FOCUS_NONE or absf(call_slot.size.x - inactive_slot.size.x) > 1.0:
			return _fail("a one-photo question should have two equal columns with only one selectable")
		call_slot.pressed.emit()
		await _frames()
		var pick_box_out := main.current.find_child("Pick_box_out", true, false) as Button
		pick_box_out.pressed.emit()
		var call_confirm := main.current.find_child("ConfirmEvidence", true, false) as Button
		if call_confirm.disabled:
			return _fail("one photo did not enable confirmation for the one-photo question")
		call_confirm.pressed.emit()
		await _frames()
		if GameState.report_evidence.get("call", []) != ["box_out"] or not inactive_slot.disabled:
			return _fail("confirming evidence should fill only the usable slot")
		Settings.solved["case07"] = true
	# The title's main button now continues; with every installed case solved it opens the files.
	main.go("title")
	await _frames()
	if (main.current.find_child("StartButton", true, false) as Button).text != UiText.t("start"):
		return _fail("title should not offer to continue when no case is open")
	Settings.solved = saved_solved
	GameState.start_case("res://data/cases/case02/case.json")
	main.go("investigation")
	await _frames()
	inv = main.current
	inv.select("C5", 0)
	inv.player.pause()
	inv.player.seek(7.0)
	await _frames()
	inv.select("C1", 0)
	if not is_zero_approx(inv.player.get_time()):
		return _fail("switching clips jumped to the previous seek position")
	await get_tree().create_timer(inv.player.get_length() + 0.6).timeout
	if not GameState.completed_clips.has("03"):
		return _fail("the helmet clip did not count as watched after natural playback")
	GameState.start_case("res://data/cases/case03/case.json")
	main.go("investigation")
	await _frames()
	inv = main.current
	if not GameState.absence_tip_seen or not inv._toast_panel.visible:
		return _fail("case03 did not show the general observation tip on first entry")
	await _shot("10_case03_observation_tip")
	main.go("report")
	await _frames()
	var fresh_scroll := main.current.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	if fresh_scroll.scroll_vertical != 0:
		return _fail("case03 inherited another case's report position")
	main.current.find_child("BackButton", true, false).pressed.emit()
	await _frames()
	inv = main.current
	if is_instance_valid(inv._toast_panel) and inv._toast_panel.visible:
		return _fail("case03 repeated its observation tip after opening a report")
	inv.select("C6", 2)
	inv.player.seek(inv.player.get_length() - 0.1)
	await get_tree().create_timer(0.5).timeout
	inv._on_mark()
	if GameState.completed_clips.has("07") or GameState.found_clues.has("nobody_came") or GameState.wrong_marks != 0:
		return _fail("seeking to the end awarded the full-clip clue or penalized the early mark")
	inv.player.seek(0.0)
	inv.player.play()
	await get_tree().create_timer(inv.player.get_length() + 0.5).timeout
	inv._on_mark()
	if not GameState.found_clues.has("nobody_came"):
		return _fail("marking the completed observation at its final frame did not award it")
	Settings.persist = false
	if not GameState.start_case("res://data/cases/case09/case.json"):
		return _fail("case09 did not load")
	main.go("investigation")
	await _frames()
	inv = main.current
	inv.select("A1", 1)
	if inv.player.is_playing() or inv.player.get_length() != 0.0:
		return _fail("case09 archive gap plays as footage")
	var marks_before := GameState.wrong_marks
	inv._on_mark()
	if GameState.wrong_marks != marks_before:
		return _fail("marking a recording gap penalized the player")
	for target in [["C1", 0, 5.0], ["C1", 0, 15.0], ["A1", 0, 8.0],
			["C9", 1, 2.0], ["C1", 3, 2.0], ["C1", 3, 6.0]]:
		inv.select(target[0], target[1])
		inv.player.pause()
		inv.player.seek(target[2])
		inv._on_mark()
	if GameState.found_clues.size() != 6:
		return _fail("case09 did not capture six distinct report clues")
	main.go("report")
	await _frames()
	var archive_report = main.current
	var archive_solution: Dictionary = GameState.case_data.raw["solution"]
	archive_report._answers = archive_solution["answers"].duplicate()
	archive_report._evidence = archive_solution["evidence"].duplicate(true)
	archive_report._on_submit()
	if main.current_name != "verdict" or GameState.last_verdict.get("result") != "correct":
		return _fail("case09 report rejected the paired footage evidence")
	if not GameState.start_case("res://data/cases/case10/case.json"):
		return _fail("case10 did not load")
	main.go("investigation")
	await _frames()
	inv = main.current
	inv.select("C2", 2)
	inv.select("A9", 2)
	var archive_date := Time.get_datetime_dict_from_unix_time(inv.player.clock_unix())
	if (inv.current_slot != 0 or not inv._slot_buttons[2].disabled
			or not inv._slot_buttons[0].text.begins_with("02:16")
			or archive_date.month != 3 or archive_date.day != 4):
		return _fail("case10 archive did not restore a valid slot or its recording date")
	inv.select("C1", 2)
	if inv._slot_buttons[2].disabled:
		return _fail("case10 live camera kept the archive's disabled slot")
	print("SMOKE OK (%d clues, %d attempts)" % [clues_found, attempts])
	# Let the verdict jingle finish so its stream is released before quitting.
	Bgm.stop(0.05)
	await get_tree().create_timer(2.0).timeout
	get_tree().quit(0)
