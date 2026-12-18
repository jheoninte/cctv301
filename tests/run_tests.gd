extends SceneTree
## Unit tests (no window). Run:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exit code 0 = all passed.

var _failures := 0
var _count := 0


func _initialize() -> void:
	L10n.set_lang("ja")  # tests check the Japanese source text
	_test_case_loads()
	_test_verdicts()
	_test_timestamp()
	_test_case_index()
	_test_season_media_and_summaries()
	_test_haptics()
	_test_bgm_tracks()
	_test_rank()
	_test_hint()
	_test_ui_bits()
	_test_l10n()
	_test_analytics()
	_test_progress_save()
	_test_watch_completion()
	_test_recent_evidence_mark()
	_test_keep_tail()
	_test_store_events()
	_test_one_store_adapter()
	print("%d checks, %d failed" % [_count, _failures])
	quit(1 if _failures > 0 else 0)


func _test_store_events() -> void:
	var store = load("res://scripts/autoload/store.gd").new()
	store.products = [{"id": "noads", "store_id": "test.noads", "fallback_price": "¥300"}]
	check(store.price("noads") == "", "purchase has no price before StoreKit responds")
	store._handle_event({"type": "product_info", "result": "ok",
		"ids": PackedStringArray(["test.noads"]), "localized_prices": PackedStringArray(["$1.99"])})
	check(store.price("noads") == "$1.99", "reads StoreKit packed localized prices")
	store.restore_status = "restore_wait"
	store._handle_event({"type": "restore", "result": "completed"})
	check(store.restore_status == "restore_empty", "finished restore with no purchase")
	store.restore_status = "restore_wait"
	store._handle_event({"type": "restore", "result": "error"})
	check(store.restore_status == "restore_failed", "failed restore gives feedback")
	store.restore_status = "restore_wait"
	store.owned["noads"] = true
	store._handle_event({"type": "restore", "result": "ok", "product_id": "test.noads"})
	check(store.restore_status == "restore_wait", "restore waits for terminal StoreKit event")
	store._handle_event({"type": "restore", "result": "completed"})
	check(store.restore_status == "restore_done", "finished restore with purchase")
	store.free()


class OneStoreEventSource extends RefCounted:
	var events: Array[Dictionary] = []

	func initialize(_public_key: String, _sku: String) -> void:
		pass

	func nextEvent() -> Dictionary:
		return {} if events.is_empty() else events.pop_front()


func _test_one_store_adapter() -> void:
	var native := OneStoreEventSource.new()
	native.events.append({"type": "product_info", "result": "ok", "product_id": "test.noads", "price": "₩5,500"})
	native.events.append({"type": "restore", "result": "completed"})
	var adapter := preload("res://scripts/autoload/android_store_adapter.gd").new(native, "key", "test.noads")
	check(adapter.get_pending_event_count() == 1 and adapter.get_pending_event_count() == 1,
		"ONE Store polling preserves the pending event")
	var event := adapter.pop_pending_event()
	check(event["ids"] == PackedStringArray(["test.noads"])
		and event["localized_prices"] == PackedStringArray(["₩5,500"]), "ONE Store uses market price")
	check(adapter.get_pending_event_count() == 1 and adapter.pop_pending_event()["result"] == "completed",
		"ONE Store forwards restore completion")
	check(adapter.get_pending_event_count() == 0, "ONE Store polling ends with an empty queue")


func check(cond: bool, what: String) -> void:
	_count += 1
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


func _case() -> CaseData:
	return CaseData.load_from_file("res://data/cases/case01/case.json")


func _test_case_loads() -> void:
	var c := _case()
	check(c.is_valid(), "case01 valid: %s" % "; ".join(c.load_errors))
	check(c.clips.size() == c.cameras.size() * c.slots.size(), "every camera has a clip for every slot")
	check(c.clue_where("small_bag") == "CAM-01 22:10", "clue_where names camera and time")
	for cam in c.cameras:
		for s in c.slots.size():
			check(not c.clip_at(str(cam["id"]), s).is_empty(), "clip exists for %s/%d" % [cam["id"], s])
	for clue_id in c.clues:
		var clip := c.clip_by_id(str(c.clue(clue_id).get("clip", "")))
		check(not clip.is_empty(), "clue %s points at a clip" % clue_id)


func _test_verdicts() -> void:
	var c := _case()
	var good := {"what": "left", "when": "t0310", "box": "resident_took", "courier": "third_party"}
	var good_ev := {"what": ["bigger_bag", "small_bag"], "when": ["white_sneakers", "door_closing"],
		"box": ["no_label_box", "box_gone"], "courier": ["courier_return", "no_label_box"]}
	check(c.raw["report"]["questions"].size() >= 3, "case01 report has 3+ questions")
	var r := Verdict.evaluate(c, good, good_ev)
	check(r.result == "correct", "correct answer -> correct (got %s)" % r.result)
	var old_box_evidence := good_ev.duplicate()
	old_box_evidence["box"] = ["box_gone", "courier_stairs"]
	r = Verdict.evaluate(c, good, old_box_evidence)
	check(r.result == "partial_evidence" and r.bad_picks.get("box", []) == ["courier_stairs"],
		"case01 box needs the earlier hallway photo")
	var bad := good.duplicate()
	bad["what"] = "abducted"
	r = Verdict.evaluate(c, bad, good_ev)
	check(r.result == "wrong", "abducted -> wrong (got %s)" % r.result)
	check(r.wrong_questions == ["what"], "special wrong conclusion still records the actual mismatch")
	check(not r.hint_clips.is_empty(), "wrong gives hint clips")
	bad = good.duplicate()
	bad["courier"] = "resident"
	r = Verdict.evaluate(c, bad, good_ev)
	check(r.result == "partial", "left + resident -> partial (got %s)" % r.result)
	bad = good.duplicate()
	bad["when"] = "t0400"
	r = Verdict.evaluate(c, bad, good_ev)
	check(r.result == "partial" and r.text == str(c.raw["report"]["questions"][1]["miss"]),
		"a wrong time says what was missed (got %s)" % r.text)
	check(r.hint_clips == ["13", "15"], "a missed question points at its own clips")
	bad["courier"] = "resident"
	r = Verdict.evaluate(c, bad, good_ev)
	check(r.wrong_questions == ["when", "courier"] and r.misses.has("when") and r.misses.has("courier"),
		"every wrong question carries its own advice (got %s)" % [r.misses.keys()])
	check(r.hint_clips.has("13") and r.hint_clips.has("16"), "hint clips cover every wrong question")
	for cid in ["case01", "case02", "case03", "case04"]:
		var cd := CaseData.load_from_file("res://data/cases/%s/case.json" % cid)
		var exp: Dictionary = cd.raw["solution"]["answers"]
		var wrong_if: Dictionary = cd.raw["solution"].get("wrong_if", {})
		for q in cd.raw["report"]["questions"]:
			if exp.has(q.id) and not wrong_if.has(q.id):
				check(str(q.get("miss", "")) != "", "%s/%s has its own advice" % [cid, q.id])
	var ev2 := good_ev.duplicate()
	ev2["what"] = ["bigger_bag", "drunk_neighbor"]
	r = Verdict.evaluate(c, good, ev2)
	check(r.result == "partial_evidence", "one wrong clue of two -> partial_evidence (got %s)" % r.result)
	check(r.bad_picks.get("what", []) == ["drunk_neighbor"], "the clue that does not back the answer is named (got %s)" % [r.bad_picks])
	ev2["what"] = ["bigger_bag", "bigger_bag"]
	r = Verdict.evaluate(c, good, ev2)
	check(r.result == "partial_evidence", "the same clue twice does not count (got %s)" % r.result)
	ev2["what"] = ["bigger_bag"]
	r = Verdict.evaluate(c, good, ev2)
	check(r.result == "partial_evidence", "one clue where two are asked -> partial_evidence (got %s)" % r.result)
	check(Verdict.picks("small_bag") == ["small_bag"], "an old save with one clue still loads")
	var bicycle := CaseData.load_from_file("res://data/cases/case02/case.json")
	var bicycle_answers: Dictionary = bicycle.raw["solution"]["answers"]
	var all_wrong := {}
	var special_wrong: Dictionary = bicycle.raw["solution"]["wrong_if"]
	for question in bicycle.raw["report"]["questions"]:
		for option in question["options"]:
			var qid: String = question["id"]
			if option["id"] != bicycle_answers[qid] and option["id"] != special_wrong.get(qid):
				all_wrong[qid] = option["id"]
				break
	check(all_wrong.size() == 3, "case02 has an all-wrong submission outside the special branch")
	r = Verdict.evaluate(bicycle, all_wrong, {})
	check(r.result == "wrong" and r.wrong_questions.size() == 3,
		"a report with zero matching conclusions cannot be partly correct")
	var bicycle_photos := {"what": ["gray_hoodie", "elevator_keys"], "how": ["key_unlock", "elevator_keys"],
		"why": ["envelope", "key_unlock"]}
	r = Verdict.evaluate(bicycle, bicycle_answers, bicycle_photos)
	check(r.weak_questions == ["how"] and r.bad_picks.get("how") == ["elevator_keys"],
		"case02: holding keys does not show how the lock was opened")
	check(r.evidence_misses.has("how"), "case02: a weak lock explanation has its own advice")
	bicycle_photos["how"] = ["key_unlock", "no_cut_chain"]
	r = Verdict.evaluate(bicycle, bicycle_answers, bicycle_photos)
	check(r.result == "correct" and r.evidence_misses.is_empty(), "case02: stronger photos resolve the feedback")
	bicycle_photos["why"] = ["elevator_keys", "no_cut_chain"]
	r = Verdict.evaluate(bicycle, bicycle_answers, bicycle_photos)
	check(r.weak_questions == ["why"], "case02: the handoff needs evidence of the woman and bicycle")
	# Every case: answers exist, each question accepts real clues, reconstruction clips exist.
	for n in range(1, 11):
		if not FileAccess.file_exists("res://data/cases/case%02d/case.json" % n):
			continue
		var cc := CaseData.load_from_file("res://data/cases/case%02d/case.json" % n)
		var sol: Dictionary = cc.raw["solution"]
		for q in cc.raw["report"]["questions"]:
			var qid := str(q["id"])
			var opts := []
			for o in q["options"]:
				opts.append(str(o["id"]))
			check(opts.has(str(sol["answers"].get(qid, ""))), "case%02d %s has its answer among the options" % [n, qid])
			check(not (sol["evidence"].get(qid, []) as Array).is_empty(), "case%02d %s accepts evidence" % [n, qid])
			for id in sol["evidence"].get(qid, []):
				check(not cc.clue(str(id)).is_empty(), "case%02d evidence %s is a clue" % [n, id])
			for clip in q.get("hint_clips", []):
				check(not cc.clip_by_id(str(clip)).is_empty(), "case%02d hint clip %s exists" % [n, clip])
		check(Reconstruction.steps(cc).size() == (cc.raw.get("reconstruction", []) as Array).size() and Reconstruction.has_steps(cc),
			"case%02d reconstruction clips all exist" % n)


func _test_timestamp() -> void:
	var u := ClipPlayer._compute_base_unix("2026/12/06", "01:15")
	var dt := Time.get_datetime_dict_from_unix_time(u)
	check(dt.day == 7 and dt.hour == 1 and dt.minute == 15, "after-midnight slot is next day")
	u = ClipPlayer._compute_base_unix("2026/12/06", "22:10")
	dt = Time.get_datetime_dict_from_unix_time(u)
	check(dt.day == 6 and dt.hour == 22, "evening slot is case date")
	u = ClipPlayer._compute_base_unix("2026/12/27", "翌23:50")
	dt = Time.get_datetime_dict_from_unix_time(u)
	check(dt.day == 28 and dt.hour == 23, "翌 evening slot is the next day")
	u = ClipPlayer._compute_base_unix("2027/01/10", "10:30", false)
	dt = Time.get_datetime_dict_from_unix_time(u)
	check(dt.day == 10 and dt.hour == 10, "daytime case keeps morning slots on the case date")
	u = ClipPlayer._compute_base_unix("2027/01/02", "01:10:05")
	dt = Time.get_datetime_dict_from_unix_time(u)
	check(dt.day == 3 and dt.hour == 1 and dt.minute == 10 and dt.second == 5, "HH:MM:SS start")
	# Camera clock offset, per-clip start and a clock jump.
	var p := ClipPlayer.new()
	p.set_clip({"id": "x", "duration": 8.0, "start": "01:10:05"}, {"clock_offset": -420},
		"01:09", "2027/01/02", "", "", false)
	dt = Time.get_datetime_dict_from_unix_time(p.clock_unix())
	check(dt.hour == 1 and dt.minute == 3 and dt.second == 5, "slow camera clock shows 01:03:05 (got %02d:%02d:%02d)" % [dt.hour, dt.minute, dt.second])
	check(ClipPlayer.recorded_timestamp({"start": "01:10:05"}, {"clock_offset": -420}, "01:09", "2027/01/02", 2.9)
		== "2027/01/03 01:03:07", "comparison photo retains the camera's offset and date")
	check(ClipPlayer.recorded_timestamp({"datetime": "2027-03-04T02:13:53", "time_jump": {"at": 6.5, "to": "02:18:00"}},
		{}, "02:12", "2027/03/14", 7.6) == "2027/03/04 02:18:01", "archive photo uses its explicit date and recorded jump")
	p.set_clip({"id": "y", "duration": 8.0, "start": "02:13:53", "time_jump": {"at": 6.5, "to": "02:18:00"}}, {},
		"02:12", "2027/01/02", "", "", false)
	p.seek(6.2)
	dt = Time.get_datetime_dict_from_unix_time(p.clock_unix())
	check(dt.minute == 13 and dt.second == 59, "clock before the jump reads 02:13:59")
	p.seek(7.6)
	dt = Time.get_datetime_dict_from_unix_time(p.clock_unix())
	check(dt.minute == 18 and dt.second == 1, "clock after the jump reads 02:18:01")
	p.set_clip({
		"id": "archive", "duration": 12.0, "datetime": "2027-02-22T02:14:01",
		"time_jump": {"at": 6.0, "to": "02:18:10"},
	}, {}, "02:13", "2027/03/03", "", "", false)
	dt = Time.get_datetime_dict_from_unix_time(p.clock_unix())
	check(dt.month == 2 and dt.day == 22 and dt.hour == 2 and dt.minute == 14 and dt.second == 1,
		"archive clock uses the clip date and time instead of the case date and slot label")
	p.seek(7.0)
	dt = Time.get_datetime_dict_from_unix_time(p.clock_unix())
	check(dt.month == 2 and dt.day == 22 and dt.hour == 2 and dt.minute == 18 and dt.second == 11,
		"archive clock resumes on the recording date after the gap")
	p.free()


func _test_recent_evidence_mark() -> void:
	var gs: Node = load("res://scripts/autoload/game_state.gd").new()
	gs.persist = false
	var player := ClipPlayer.new()
	player.track_evidence_frames = true
	var clip := {"id": "test", "duration": 8.0, "anomalies": [
		{"clue": "first", "start": 2.0, "end": 3.0},
		{"clue": "second", "start": 4.0, "end": 5.0},
	]}
	var camera := {"label": "CAM", "name": "Camera"}
	player.set_clip(clip, camera, "10:00", "2026/01/01", "", "res://assets/keyframes/case01/C1.jpg", false)
	player.seek(2.85)
	player.play()
	player._process(0.1)
	player._process(0.1)
	player.pause()
	var frame: Dictionary = player.recent_evidence_frames.get(0, {})
	var photo := frame.get("photo") as Texture2D
	check(photo != null, "recent mark caches the actual evidence frame")
	var exact: Dictionary = gs.mark(clip, 4.0, player.recent_evidence_frames)
	check(exact.clue == "second" and not exact.has("recent_photo"), "current evidence wins over previous evidence")
	var late: Dictionary = gs.mark(clip, 3.8, player.recent_evidence_frames)
	check(late.status == "new" and late.clue == "first" and photo != null and late.get("recent_photo") == photo,
		"late mark uses the previously seen evidence photo")
	check(is_equal_approx(float(gs.found_at.get("first", -1.0)), 2.95) and gs.wrong_marks == 0,
		"late mark saves evidence time and does not penalize the player")
	check(gs.mark(clip, 3.8, player.recent_evidence_frames).status == "already" and gs.wrong_marks == 0,
		"repeating an accepted late mark reports that the clue was already recorded")
	gs.found_clues.clear()
	var first_only := {"anomalies": [clip["anomalies"][0]]}
	check(gs.mark(first_only, 4.46, {0: frame}).status == "none",
		"expired frames cannot award a late mark")
	player.seek(3.7)
	check(player.recent_evidence_frames.is_empty() and gs.mark(clip, 3.7, player.recent_evidence_frames).status != "new",
		"seeking clears recent frames and cannot award evidence it skipped")
	player.seek(2.85)
	player.play()
	player._process(0.1)
	player.set_clip(clip, camera, "10:00", "2026/01/01", "", "", false)
	check(player.recent_evidence_frames.is_empty(), "changing clips clears recent frames")
	player.free()
	gs.free()


func _test_case_index() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/cases/index.json"))
	check(typeof(d) == TYPE_DICTIONARY, "index.json parses")
	var products := {}
	for p in d.get("products", []):
		products[str(p.get("id", ""))] = true
		check(str(p.get("store_id", "")).begins_with("jp.interest.cctv301."), "store id has bundle prefix")
	var free := 0
	for e in d.get("cases", []):
		var prod := str(e.get("product", ""))
		var installed := FileAccess.file_exists(str(e.get("path", "")))
		check(int(e.get("act", 0)) >= 1, "case %s has an act" % e.get("id"))
		if not installed:
			check(not str(e.get("teaser", "")).is_empty(), "coming case %s has a teaser" % e.get("id"))
		elif prod == "":
			free += 1
		else:
			check(products.has(prod), "case %s uses a known product" % e.get("id"))
		if installed:
			var c := CaseData.load_from_file(str(e["path"]))
			check(c.is_valid(), "case %s is valid" % e.get("id"))
			check(c.id == str(e.get("id")), "case %s id matches index" % e.get("id"))
	check(free >= 1, "at least one free case")
	# Acts: every case's act is listed, acts run in order, and each act has a name.
	var act_names := {}
	for a in d.get("acts", []):
		act_names[int(a.get("act", 0))] = str(a.get("name", ""))
	var last_act := 1
	for e in d.get("cases", []):
		var a := int(e.get("act", 1))
		check(act_names.has(a) and act_names[a] != "", "act %d of %s is named" % [a, e.get("id")])
		check(a >= last_act, "acts run in order at %s" % e.get("id"))
		last_act = a


func _test_season_media_and_summaries() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cases/index.json"))
	var summaries := {}
	for entry: Dictionary in index.get("cases", []):
		var data := CaseData.load_from_file(str(entry.get("path", "")))
		if not data or not data.is_valid():
			continue
		for camera: Dictionary in data.cameras:
			var camera_id := str(camera["id"])
			check(not data.keyframe_path(camera_id).is_empty(), "%s/%s has a keyframe" % [data.id, camera_id])
		if entry.has("cover_camera"):
			check(not data.keyframe_path(str(entry["cover_camera"])).is_empty(), "%s has its chosen cover" % data.id)
		for clip: Dictionary in data.clips:
			var video := data.video_path(clip)
			var clip_name := "%s/%s" % [data.id, clip["id"]]
			if clip.get("no_signal", false):
				check(video.is_empty(), "%s has an intentional recording gap" % clip_name)
			else:
				check(not video.is_empty() and not video.contains("/_placeholder/"), "%s has production footage" % clip_name)
		var summary := str(data.raw["verdicts"]["correct"]["text"])
		check(not summary.is_empty() and not summaries.has(summary), "%s has its own solution summary" % data.id)
		summaries[summary] = true


func _test_haptics() -> void:
	var patterns: Dictionary = load("res://scripts/autoload/haptics.gd").PATTERNS
	var ok := true
	for k in patterns:
		for p in patterns[k]:
			if p.size() != 3 or int(p[1]) <= 0 or int(p[1]) > 200 or float(p[2]) < 0.0 or float(p[2]) > 1.0:
				ok = false
	check(ok, "haptic pulses are [start, 1..200 ms, 0..1]")
	for k in ["tap", "shutter", "miss", "heartbeat", "stinger", "stamp", "correct", "wrong"]:
		check(patterns.has(k), "haptic pattern %s exists" % k)


func _test_bgm_tracks() -> void:
	var volumes: Dictionary = load("res://scripts/autoload/bgm.gd").VOLUME_DB
	for t in ["title", "prologue", "briefing", "investigation", "investigation_night", "report", "solved", "interlude"]:
		check(ResourceLoader.exists("res://assets/audio/bgm/%s.ogg" % t), "bgm track %s exists" % t)
		check(volumes.has(t), "bgm track %s has a volume" % t)


func _test_rank() -> void:
	check(Rank.compute(1, 0) == "S", "first try, clean marks = S")
	check(Rank.compute(1, 5) == "A", "first try, many wrong marks = A")
	check(Rank.compute(3, 0) == "B", "third report = B")
	check(Rank.best("A", "S") == "S" and Rank.best("B", "") == "B", "best rank keeps the higher one")


func _test_hint() -> void:
	var c := _case()
	var ev: Dictionary = c.raw["solution"]["evidence"]
	# Nothing found: point at the first clue of the first question.
	var first := Hint.next_clue(c, [])
	var first_clip := str(c.clue(first).get("clip", ""))
	var other := Hint.next_clue(c, [], [], [first_clip])
	check(other != "" and str(c.clue(other).get("clip", "")) != first_clip,
		"a paid hint skips a clip that already has a free ★")
	check(first == str(ev["what"][0]), "first hint is the first listed clue (got %s)" % first)
	check(not c.clip_by_id(str(c.clue(first).get("clip", ""))).is_empty(), "hint clue has a clip")
	# A question already covered is skipped in favour of one with no evidence.
	var h := Hint.next_clue(c, ["small_bag", "bigger_bag", "white_sneakers", "door_closing", "box_gone", "courier_stairs", "drunk_neighbor"])
	check(ev["courier"].has(h), "hint goes to the question still short of clues (got %s)" % h)
	h = Hint.next_clue(c, ["small_bag"])
	check(ev["what"].has(h), "one clue is not enough: the report asks for two (got %s)" % h)

	# After a report gets "when" wrong, the hint starts from that question's clues,
	# and points back at one already found rather than somewhere unrelated.
	var when_clues: Array = c.raw["solution"]["evidence"]["when"]
	var fh := Hint.next_clue(c, [], [], [], ["when"])
	check(when_clues.has(fh), "hint after a wrong 'when' points at a 'when' clue (got %s)" % fh)
	var all_found: Array = []
	for cl in c.clues:
		all_found.append(str(cl) if cl is String else str(cl.get("id", "")))
	fh = Hint.next_clue(c, all_found, [], [], ["when"])
	check(when_clues.has(fh), "hint re-points at a found clue of the wrong question")
	check(Hint.next_clue(c, all_found) == "", "no focus and all found: no hint")
	check(Review.should_ask("case01", []) and Review.should_ask("case02", ["case01"]) and not Review.should_ask("case01", ["case01"]) \
		and not Review.should_ask("case03", []), "review prompt after case 1 and case 2 only, once each")
	check(not Hint.real_clues(c).has("stair_flicker") and c.clue("stair_flicker").size() > 0, "decoys are not real clues")
	# Already hinted clues are passed over while others remain.
	h = Hint.next_clue(c, [], [first])
	check(h != first and h != "", "second hint points somewhere new (got %s)" % h)
	# Never a clue that was already found, never a red herring.
	var all_valid: Array = []
	for q in ev:
		for id in ev[q]:
			if not all_valid.has(id):
				all_valid.append(id)  # a clue can back more than one question
	var found: Array = []
	for i in 20:
		h = Hint.next_clue(c, found)
		if h == "":
			break
		check(not found.has(h) and all_valid.has(h), "hint %s is new and valid" % h)
		found.append(h)
	check(Hint.next_clue(c, found) == "", "no hint once every valid clue is found")
	check(found.size() == all_valid.size(), "hints walk through every valid clue")
	# Every hint clue in every case points at an existing clip.
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/cases/index.json"))
	for e in d.get("cases", []):
		if not FileAccess.file_exists(str(e.get("path", ""))):
			continue
		var cc := CaseData.load_from_file(str(e["path"]))
		var seen: Array = []
		for i in 30:
			h = Hint.next_clue(cc, seen)
			if h == "":
				break
			check(not cc.clip_by_id(str(cc.clue(h).get("clip", ""))).is_empty(),
				"case %s hint %s has a clip" % [cc.id, h])
			seen.append(h)
	# The ad unit switches to Google's test unit in debug builds.
	var ads = load("res://scripts/autoload/ads.gd")
	check(str(ads.TEST_REWARDED_UNIT).begins_with("ca-app-pub-3940256099942544/"), "debug uses Google test unit")
	check(str(ads.REWARDED_UNIT).begins_with("ca-app-pub-6762072012517736/"), "release uses the app's unit")
	# Off iOS there are no consent popups: the first screen must not wait.
	var ads_node: Node = ads.new()
	ads_node._ready()
	check(ads_node.consent_done, "consent is done at once without the iOS plugin")
	check(not ads_node.is_ready(), "ordinary desktop launches have no rewarded ad")
	var got := []
	ads_node.show_rewarded(func(r: String) -> void: got.append(r))
	check(got == ["unavailable"], "missing native ad gives no reward (got %s)" % [got])
	ads_node.free()


func _test_ui_bits() -> void:
	var icon := UiKit.ad_icon(30)
	check(icon != null and icon.get_height() == 30 and icon.get_width() == 42, "ad icon size")
	var img := icon.get_image()
	check(img.get_pixel(5, 15).a > 0.9, "ad icon body is filled")
	check(img.get_pixel(21, 15).a < 0.1, "ad icon play triangle is cut out")
	check(img.get_pixel(0, 0).a < 0.1, "ad icon corners are rounded")
	# Japanese line breaking (no 。 at a line start) needs ICU data in exports.
	check(ProjectSettings.get_setting("internationalization/locale/include_text_server_data", false),
		"exports include text server (ICU) data")


func _test_l10n() -> void:
	var picks := {"ja_JP": "ja", "ko_KR": "ko", "en_US": "en", "en_GB": "en", "zh_CN": "zh_CN",
		"zh_Hans_CN": "zh_CN", "zh-Hans-HK": "zh_CN", "zh_TW": "zh_TW", "zh_Hant_TW": "zh_TW",
		"zh_HK": "zh_TW", "zh-Hant-MO": "zh_TW", "zh": "zh_CN", "fr_FR": "fr", "de": "de", "es_ES": "es_419", "pt_PT": "pt_BR", "ar_SA": "ar", "in_ID": "id", "": "en"}
	for loc in picks:
		check(L10n.pick(loc) == picks[loc], "locale %s -> %s (got %s)" % [loc, picks[loc], L10n.pick(loc)])
	var ja_start := UiText.t("start")
	var ja_case := CaseData.load_from_file("res://data/cases/case01/case.json")
	var case04 := CaseData.load_from_file("res://data/cases/case04/case.json")
	var next_day_labels := {"ko": "다음 날 10:00", "en": "Next day 10:00", "zh_CN": "次日 10:00", "zh_TW": "隔日 10:00"}
	for lang in ["ko", "en", "zh_CN", "zh_TW"]:
		L10n.set_lang(lang)
		check(case04.slot_display(2).replace("\u2060", "") == next_day_labels[lang],
			"%s: next-day slot label translated" % lang)
		check(case04.slot_display(0) == "22:00", "%s: normal slot displays its time" % lang)
		check(UiText.t("start") != ja_start, "%s: UI text translated" % lang)
		check(UiText.t("hint_point").count("%s") == 3, "%s: hint keeps its 3 placeholders" % lang)
		check(UiText.t("choose_evidence_count").count("%d") == 1, "%s: evidence count keeps its placeholder" % lang)
		if lang == "en":
			check(UiText.t("coach_mark").contains(UiText.t("mark")), "en: tutorial uses the mark button label")
		for entry in ["case01", "case02", "case03", "case04"]:
			var c := CaseData.load_from_file("res://data/cases/%s/case.json" % entry)
			check(c.is_valid(), "%s %s still valid after translation" % [lang, entry])
			if entry == "case01":
				check(c.title != ja_case.title, "%s: case title translated" % lang)
				check(str(c.clue("small_bag").get("title")) != str(ja_case.clue("small_bag").get("title")),
					"%s: clue translated" % lang)
				check(str(c.raw["verdicts"]["correct"]["text"]) != str(ja_case.raw["verdicts"]["correct"]["text"]),
					"%s: verdict translated" % lang)
	for lang in L10n.SUPPORTED.slice(5):
		L10n.set_lang(lang)
		var translation := TranslationServer.get_translation_object(TranslationServer.get_locale())
		check(translation != null and translation.get_message(&"ui.start") != &"",
			"%s: direct translation loaded" % lang)
		check(UiText.t("start") != ja_start, "%s: start button translated" % lang)
		check(UiText.t("hint_point").count("%s") == 3, "%s: report formatting survives" % lang)
		UiKit.reset_fonts()
		for ch in String(UiText.t("start")):
			check(UiKit.ui_font().has_char(ch.unicode_at(0)), "%s: UI font covers %s" % [lang, ch])
	L10n.set_lang("ar")
	var player := ClipPlayer.new()
	check(player.layout_direction == Control.LAYOUT_DIRECTION_LTR, "Arabic CCTV overlay stays LTR")
	player.free()
	var timestamps := L10n._isolate_recording_tokens("CAM-07 02:13:58 → 02:18:02")
	check(timestamps == "\u2066CAM-07\u2069 \u206602:13:58 → 02:18:02\u2069",
		"Arabic camera ID and archive range stay LTR")
	L10n.set_lang("ja")
	UiKit.reset_fonts()
	check(case04.slot_display(2) == case04.slot_time(2) and case04.slot_time(2) == "翌10:00",
		"Japanese label and timestamp input preserve the source next-day time")
	check(UiText.t("start") == ja_start, "back to Japanese")
func _test_analytics() -> void:
	var script = load("res://scripts/autoload/analytics.gd")
	check(script.valid_name("case_solved") and not script.valid_name("1bad") and not script.valid_name("has space")
		and not script.valid_name("x".repeat(41)), "analytics event name rules")
	var a: Node = script.new()
	a._ready()
	check(not a.enabled(), "analytics is off without the iOS plugin")
	a.log_event("case_start", {"case_id": "case01", "ok": true, "n": 2, "long": "x".repeat(150)})
	a.log_event("bad name")
	if OS.is_debug_build():
		var e: Dictionary = a.last("case_start")
		check(e.get("params", {}).get("case_id") == "case01", "event kept for tests in debug")
		check(e["params"]["ok"] == 1 and e["params"]["n"] == 2, "bools become 0/1, numbers stay")
		check(str(e["params"]["long"]).length() == 100, "long values are cut to 100 chars")
		check(a.last("bad name").is_empty(), "invalid names are dropped")
	a.free()


func _test_progress_save() -> void:
	var path := "user://test_progress.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var gs: Node = load("res://scripts/autoload/game_state.gd").new()
	gs.save_path = path
	gs.photo_dir = "user://test_photos"
	check(gs.start_case(), "progress: case starts")
	gs.persist = true
	var c: CaseData = gs.case_data
	var clip := {}
	for cl in c.clips:
		if not cl.get("anomalies", []).is_empty():
			clip = cl
			break
	var a: Dictionary = clip["anomalies"][0]
	var moment := float(a["end"]) + 0.2
	var single := {"anomalies": [a]}
	check(gs.mark(single, moment)["status"] == "near" and gs.found_clues.is_empty(),
		"mark: near misses offer guidance without awarding evidence")
	gs.mark(clip, (float(a["start"]) + float(a["end"])) / 2.0)
	check(gs.mark(single, moment)["status"] == "none", "mark: a recorded clue no longer gives a near hint")
	check(gs.mark(clip, -1.0)["status"] == "none", "mark: a distant miss gets ordinary feedback")
	gs.mark_viewed(clip)
	gs.mark_clip_completed(clip)
	gs.set_report_draft({"q1": "x"}, {"q1": str(a["clue"])})
	gs.report_scroll = {"question": "q1", "offset": 72}
	gs.absence_tip_seen = true
	gs.save_progress()
	var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
	gs.set_clue_photo(str(a["clue"]), ImageTexture.create_from_image(img))
	gs.start_case()  # simulates the next launch
	check(gs.found_clues == [str(a["clue"])], "progress: found evidence comes back after restart")
	check(gs.wrong_marks == 3 and gs.viewed_clips.has(str(clip["id"])), "progress: near marks and other misses count across restarts")
	check(gs.completed_clips.has(str(clip["id"])), "progress: completed footage survives restart")
	check(gs.report_answers.get("q1") == "x", "progress: report draft comes back")
	check(gs.report_scroll == {"question": "q1", "offset": 72} and gs.absence_tip_seen,
		"progress: report position and observation tip survive restart")
	check(gs.clue_photos.has(str(a["clue"])), "progress: evidence photo comes back")
	gs.clear_progress(gs.case_id)
	gs.start_case()
	check(gs.found_clues.is_empty(), "progress: cleared after the case is solved")
	check(gs.report_scroll.is_empty() and not gs.absence_tip_seen, "progress: a fresh case starts without the old report position")
	gs.persist = false
	gs.start_case("res://data/cases/case03/case.json")
	var absence: Dictionary = gs.case_data.clip_by_id("07")
	check(gs.mark(absence, 4.0).status == "watch_first" and gs.wrong_marks == 0 and gs.found_clues.is_empty(),
		"case03: a full-clip observation asks the player to finish watching without penalizing them")
	gs.mark_clip_completed(absence)
	check(gs.mark(absence, 8.0).status == "new" and gs.mark(absence, 0.0).status == "already",
		"case03: after watching, the whole clip is valid and the clue is awarded once")
	gs.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_watch_completion() -> void:
	var player := ClipPlayer.new()
	var clip := {"duration": 2.0}
	player.set_clip(clip, {}, "22:00", "2026/12/06", "", "", false)
	player.seek(1.8)
	player.play()
	player._process(0.3)
	check(not player.watched_to_end(), "watch status: scrubbing to the end does not count")
	player.seek(0.0)
	player.play()
	for i in 20:
		player._process(0.1)
	check(player.watched_to_end(), "watch status: continuous playback counts")
	player.set_clip(clip, {}, "22:00", "2026/12/06", "", "", false)
	check(not player.watched_to_end(), "watch status: progress does not leak between clips")
	player.free()


func _test_keep_tail() -> void:
	var s := L10n.keep_tail("あなたは、映像解析を請け負う調査員。")
	check(s.replace("\u2060", "") == "あなたは、映像解析を請け負う調査員。", "keep_tail keeps the text")
	check(s.ends_with("調\u2060査\u2060員\u2060。") and s.contains("う\u2060調"), "keep_tail glues the last characters (ja)")
	check(L10n.keep_tail("短い").replace("\u2060", "") == "短い", "keep_tail leaves short lines' text alone")
	var verdict_line := L10n.keep_tail("1問の結論が、映像と食い違っている。（全4問）")
	check(verdict_line.contains("食\u2060い\u2060違\u2060っ\u2060て\u2060い\u2060る"), "ja phrases stay whole (no 食い/違ってい/る)")
	check(not verdict_line.contains("が\u2060、") or verdict_line.contains("、映"), "ja may still break after 、")
	check(not L10n.keep_tail("住人がマンションを出たのはいつ？").contains("が\u2060マ"), "ja may break where a hiragana run ends")
	check(L10n.keep_tail("黒いショルダーバッグだけを持って帰宅した。").contains("ダ\u2060ー"), "kinsoku: ー never starts a line")
	check(L10n.keep_tail("黒いショルダーバッグだけを持って帰宅した。").contains("シ\u2060ョ\u2060ル"), "katakana words stay whole")
