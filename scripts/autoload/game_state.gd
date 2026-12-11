extends Node
## Autoload "GameState": progress of the case currently being played.
## UI screens read and write through here; no screen talks to another directly.

signal clue_found(clue_id: String)
signal hints_changed

const DEFAULT_CASE := "res://data/cases/case01/case.json"
## Unsolved progress per case survives app restarts (cleared once solved).
const SAVE_PATH := "user://progress.cfg"
const PHOTO_DIR := "user://photos"
const NEAR_MARK_SECONDS := 0.45

var case_data: CaseData
var case_id := ""
var case_path := ""
var found_clues: Array[String] = []
var found_at: Dictionary = {}  # clue id -> seconds into its clip where it was marked
var clue_photos: Dictionary = {}  # clue id -> Texture2D snapshot of the frame where it was found
var viewed_clips: Dictionary = {}  # clip id -> true
var completed_clips: Dictionary = {}  # clip id -> watched from start to finish
var hint_clips: Array[String] = []
var hinted_clues: Array[String] = []  # clues the hint button pointed at
var wrong_marks := 0
var attempts := 0
## Seconds spent on the footage and the report for the open case (shown on the share card).
var play_seconds := 0.0
## Reports judged partly right. The verdict tells more each time (see verdict_stage).
var partial_reports := 0
## The player used a hint on this verdict: show what was missed and where.
var verdict_revealed := false
## 答えを見る was used for the current verdict.
var answer_shown := false
## Clip id -> [start, end]: the part of a ★ clip to watch (gold band on the seek bar).
var hint_segments := {}
var last_verdict: Dictionary = {}
var report_answers: Dictionary = {}  # question id -> answer id (draft report)
var report_focus_question := ""  # one-shot target when returning from the verdict
var report_evidence: Dictionary = {}  # question id -> clue id (draft report)
var report_scroll: Dictionary = {}  # question id and offset within the question
var absence_tip_seen := false
## Save progress to disk. Off for automated test / demo runs.
var persist := true
var save_path := SAVE_PATH
var photo_dir := PHOTO_DIR
## Show the clip description under real footage too (debug). Placeholder clips always show it.
var debug_captions := false


func _ready() -> void:
	# Automated runs (unit tests, smoke, demo recording) never touch the save.
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for flag in ["--smoke", "--demo", "--script", "--test"]:
		if flag in args:
			persist = false


func start_case(path: String = DEFAULT_CASE) -> bool:
	case_data = CaseData.load_from_file(path)
	case_id = case_data.id
	case_path = path
	found_clues.clear()
	found_at.clear()
	clue_photos.clear()
	viewed_clips.clear()
	completed_clips.clear()
	hint_clips.clear()
	hinted_clues.clear()
	wrong_marks = 0
	attempts = 0
	play_seconds = 0.0
	partial_reports = 0
	verdict_revealed = false
	answer_shown = false
	hint_segments = {}
	last_verdict = {}
	record_mode = false
	verdict_seen = false
	view = {}
	report_answers.clear()
	report_focus_question = ""
	report_evidence.clear()
	report_scroll.clear()
	absence_tip_seen = false
	if not case_data.is_valid():
		push_error("Case failed to load: %s" % "\n".join(case_data.load_errors))
		return false
	if persist:
		_load_progress()
	Analytics.log_event("case_start", {"case_id": case_id})
	return true


## Reload the case text in the current language, keeping all progress.
func relocalize() -> void:
	if case_path == "":
		return
	var fresh := CaseData.load_from_file(case_path)
	if fresh.is_valid():
		case_data = fresh


## Snapshot for an evidence card: the captured frame, else the camera keyframe.
func clue_photo(clue_id: String) -> Texture2D:
	if clue_photos.has(clue_id):
		return clue_photos[clue_id]
	var clip := case_data.clip_by_id(str(case_data.clue(clue_id).get("clip", "")))
	var kf := case_data.keyframe_path(str(clip.get("camera", "")))
	return load(kf) if kf != "" else null


func mark_viewed(clip: Dictionary) -> void:
	var id := str(clip.get("id", ""))
	if viewed_clips.has(id):
		return
	viewed_clips[id] = true
	save_progress()


func mark_clip_completed(clip: Dictionary) -> void:
	var id := str(clip.get("id", ""))
	if id.is_empty() or completed_clips.has(id):
		return
	completed_clips[id] = true
	save_progress()


## Keep the frame where a clue was found (also written to disk).
func set_clue_photo(clue_id: String, tex: Texture2D) -> void:
	clue_photos[clue_id] = tex
	if not persist or tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute(photo_dir)
	img.save_jpg(_photo_path(clue_id), 0.85)


## Remember the draft report so it is still filled in next time.
func set_report_draft(answers: Dictionary, evidence: Dictionary) -> void:
	report_answers = answers.duplicate()
	report_evidence = evidence.duplicate()
	save_progress()


## Player tapped "mark anomaly" at time t (seconds) in clip.
## A near miss offers replay advice and still counts as an incorrect mark.
func mark(clip: Dictionary, t: float) -> Dictionary:
	var near := false
	var watch_first := false
	for a in clip.get("anomalies", []):
		var start := float(a.get("start", 0.0))
		var end := float(a.get("end", 0.0))
		var clue_id := str(a.get("clue", ""))
		if t >= start and t <= end:
			if found_clues.has(clue_id):
				return {"status": "already", "clue": clue_id}
			if a.get("requires_full_view", false) and not completed_clips.has(str(clip.get("id", ""))):
				watch_first = true
				continue
			found_clues.append(clue_id)
			found_at[clue_id] = t
			Analytics.log_event("clue_found", {"case_id": case_id, "clue_id": clue_id,
				"count": found_clues.size()})
			save_progress()
			clue_found.emit(clue_id)
			return {"status": "new", "clue": clue_id}
		if not found_clues.has(clue_id) and minf(absf(t - start), absf(t - end)) <= NEAR_MARK_SECONDS:
			near = true
	if watch_first:
		return {"status": "watch_first", "clue": ""}
	wrong_marks += 1
	save_progress()
	return {"status": "near" if near else "none", "clue": ""}


func clip_has_found_clue(clip: Dictionary) -> bool:
	for a in clip.get("anomalies", []):
		if found_clues.has(str(a.get("clue", ""))):
			return true
	return false


func submit_report(answers: Dictionary, evidence: Dictionary) -> Dictionary:
	var verdict := Verdict.evaluate(case_data, answers, evidence)
	var result := str(verdict.get("result", ""))
	if result == "correct":
		var rank := Rank.compute(attempts + 1, wrong_marks)
		if Settings.set_solved(case_id, rank) != OK:
			push_warning("Could not save completion for %s; keeping the case draft." % case_id)
			return {}
	attempts += 1
	last_verdict = verdict
	verdict_seen = false
	Analytics.log_event("report_submit", {"case_id": case_id,
		"result": str(last_verdict.get("result", "")),
		"correct": str(last_verdict.get("result", "")) == "correct", "attempt": attempts})
	verdict_revealed = false
	answer_shown = false
	if result.begins_with("partial"):
		partial_reports += 1
	# A wrong conclusion points at the footage at once; a partly right report
	# keeps its ★ clips back until the third try or a hint (verdict_stage).
	if result == "wrong" or (result.begins_with("partial") and verdict_stage() >= 3):
		_star_verdict_clips()
	if result == "correct":
		clear_progress(case_id)  # Keep the draft until the completion is on disk.
	else:
		save_progress()
	hints_changed.emit()
	return last_verdict


## How much a partly right verdict tells: 1 = only how many questions are off,
## 2 = also which ones, what to rethink and which evidence photos are wrong (✕),
## 3 = also the ★ clips to rewatch, with the part to watch marked,
## 4 = also a 答えを見る button.
func verdict_stage() -> int:
	var stage := clampi(partial_reports, 1, 4)
	return maxi(stage, 3) if verdict_revealed else stage


## The questions a partly right verdict is about.
func off_questions() -> Array:
	var r := last_verdict
	return r.get("weak_questions" if str(r.get("result", "")) == "partial_evidence" else "wrong_questions", [])


## 答えを見る: put the right answers (and the right evidence already found) into
## the report draft for the questions this verdict is about.
func show_answer() -> void:
	answer_shown = true
	var sol: Dictionary = case_data.raw.get("solution", {})
	for qid in off_questions():
		report_answers[qid] = str(sol.get("answers", {}).get(qid, ""))
		var picks: Array = []
		for id in sol.get("evidence", {}).get(qid, []):
			if found_clues.has(str(id)) and picks.size() < Verdict.picks_needed(case_data, str(qid)):
				picks.append(str(id))
		while picks.size() < Verdict.picks_needed(case_data, str(qid)):
			picks.append("")
		report_evidence[qid] = picks
	save_progress()


## A hint on the verdict screen: tell everything about this report now.
func reveal_verdict() -> void:
	verdict_revealed = true
	_star_verdict_clips()
	save_progress()
	hints_changed.emit()


func _star_verdict_clips() -> void:
	for clip_id in last_verdict.get("hint_clips", []):
		if not hint_clips.has(str(clip_id)):
			hint_clips.append(str(clip_id))
	# Mark where in each ★ clip a clue for the questions in doubt shows.
	var valid := []
	for qid in off_questions():
		valid.append_array(case_data.raw.get("solution", {}).get("evidence", {}).get(qid, []))
	for clip_id in last_verdict.get("hint_clips", []):
		var clip := case_data.clip_by_id(str(clip_id))
		for a in clip.get("anomalies", []):
			if valid.has(str(a.get("clue", ""))):
				hint_segments[str(clip_id)] = [float(a.get("start", 0.0)), float(a.get("end", 0.0))]
				break


## Hint button: the clue to point at next ("" when nothing is left to find).
func next_hint_clue() -> String:
	return Hint.next_clue(case_data, found_clues, hinted_clues, hint_clips, hint_focus())


## Questions the last report got wrong (or could not back), for the hint to start from.
func hint_focus() -> Array:
	var result := str(last_verdict.get("result", ""))
	if result == "wrong":
		var out: Array = []
		for qid in case_data.raw.get("solution", {}).get("wrong_if", {}):
			out.append(str(qid))
		return out
	if result.begins_with("partial"):
		return off_questions()
	return []


## Give the hint: remember it and put a ★ on the clue's clip. Returns the clip.
func use_hint(clue_id: String) -> Dictionary:
	var clip := case_data.clip_by_id(str(case_data.clue(clue_id).get("clip", "")))
	if clip.is_empty():
		return {}
	if not hinted_clues.has(clue_id):
		hinted_clues.append(clue_id)
	var clip_id := str(clip.get("id", ""))
	if not hint_clips.has(clip_id):
		hint_clips.append(clip_id)
	save_progress()
	hints_changed.emit()
	return clip


func save_progress() -> void:
	if not persist or case_id == "":
		return
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	cfg.set_value(case_id, "found_clues", found_clues.duplicate())
	cfg.set_value(case_id, "found_at", found_at.duplicate())
	cfg.set_value(case_id, "viewed_clips", viewed_clips.keys())
	cfg.set_value(case_id, "completed_clips", completed_clips.keys())
	cfg.set_value(case_id, "hint_clips", hint_clips.duplicate())
	cfg.set_value(case_id, "hinted_clues", hinted_clues.duplicate())
	cfg.set_value(case_id, "wrong_marks", wrong_marks)
	cfg.set_value(case_id, "attempts", attempts)
	cfg.set_value(case_id, "play_seconds", play_seconds)
	cfg.set_value(case_id, "partial_reports", partial_reports)
	cfg.set_value(case_id, "hint_segments", hint_segments.duplicate())
	cfg.set_value(case_id, "report_answers", report_answers.duplicate())
	cfg.set_value(case_id, "report_evidence", report_evidence.duplicate())
	cfg.set_value(case_id, "report_scroll", report_scroll.duplicate())
	cfg.set_value(case_id, "absence_tip_seen", absence_tip_seen)
	cfg.save(save_path)


func clear_progress(id: String) -> void:
	if not persist or id == "":
		return
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK and cfg.has_section(id):
		cfg.erase_section(id)
		cfg.save(save_path)
	var dir := DirAccess.open(photo_dir)
	if dir:
		for f in dir.get_files():
			if f.begins_with(id + "__"):
				dir.remove(f)


func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK or not cfg.has_section(case_id):
		return
	for c in cfg.get_value(case_id, "found_clues", []):
		var cid := str(c)
		if case_data.clue(cid).is_empty() or found_clues.has(cid):
			continue  # skip clues a case update removed
		found_clues.append(cid)
		if FileAccess.file_exists(_photo_path(cid)):
			var img := Image.load_from_file(_photo_path(cid))
			if img:
				clue_photos[cid] = ImageTexture.create_from_image(img)
	var at = cfg.get_value(case_id, "found_at", {})
	if at is Dictionary:
		found_at = at
	for c in cfg.get_value(case_id, "viewed_clips", []):
		viewed_clips[str(c)] = true
	for c in cfg.get_value(case_id, "completed_clips", []):
		completed_clips[str(c)] = true
	for c in cfg.get_value(case_id, "hint_clips", []):
		hint_clips.append(str(c))
	for c in cfg.get_value(case_id, "hinted_clues", []):
		hinted_clues.append(str(c))
	wrong_marks = int(cfg.get_value(case_id, "wrong_marks", 0))
	attempts = int(cfg.get_value(case_id, "attempts", 0))
	play_seconds = float(cfg.get_value(case_id, "play_seconds", 0.0))
	partial_reports = int(cfg.get_value(case_id, "partial_reports", 0))
	var seg = cfg.get_value(case_id, "hint_segments", {})
	if seg is Dictionary:
		hint_segments = seg
	var ra = cfg.get_value(case_id, "report_answers", {})
	if ra is Dictionary:
		report_answers = ra
	var re = cfg.get_value(case_id, "report_evidence", {})
	if re is Dictionary:
		report_evidence = re
	var saved_scroll = cfg.get_value(case_id, "report_scroll", {})
	if saved_scroll is Dictionary:
		report_scroll = saved_scroll
	absence_tip_seen = bool(cfg.get_value(case_id, "absence_tip_seen", false))


## Clues found so far in a case's saved (unsolved) progress, -1 when there is none.
func saved_found_count(id: String) -> int:
	if not persist:
		return -1
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK or not cfg.has_section(id):
		return -1
	return (cfg.get_value(id, "found_clues", []) as Array).size()


## Count investigation time (not in a solved case's record).
func add_play_time(delta: float) -> void:
	if not record_mode and case_id != "":
		play_seconds += delta


## 754 s -> "12:34", 4000 s -> "1:06:40".
static func format_play_time(seconds: float) -> String:
	var t := int(seconds)
	if t >= 3600:
		return "%d:%02d:%02d" % [t / 3600, (t / 60) % 60, t % 60]
	return "%d:%02d" % [t / 60, t % 60]


## Solved case shown again from the case list: the true verdict, no new rank.
var record_mode := false
## Camera / time slot / position on screen, so options or the report bring you back to them.
var view := {}
## The verdict screen already played its stamp / counted the solve for last_verdict.
var verdict_seen := false


func open_record() -> void:
	var v: Dictionary = case_data.raw.get("verdicts", {}).get("correct", {})
	last_verdict = {"result": "correct", "title": str(v.get("title", "")), "text": str(v.get("text", "")), "hint_clips": []}
	record_mode = true
	verdict_seen = false


func has_progress() -> bool:
	return not found_clues.is_empty() or not viewed_clips.is_empty()


func _photo_path(clue_id: String) -> String:
	return "%s/%s__%s.jpg" % [photo_dir, case_id, clue_id]
