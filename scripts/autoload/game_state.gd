extends Node
## Autoload "GameState": progress of the case currently being played.
## UI screens read and write through here; no screen talks to another directly.

signal clue_found(clue_id: String)
signal hints_changed

const DEFAULT_CASE := "res://data/cases/case01/case.json"

var case_data: CaseData
var case_id := ""
var found_clues: Array[String] = []
var found_at: Dictionary = {}  # clue id -> seconds into its clip where it was marked
var clue_photos: Dictionary = {}  # clue id -> Texture2D snapshot of the frame where it was found
var viewed_clips: Dictionary = {}  # clip id -> true
var hint_clips: Array[String] = []
var hinted_clues: Array[String] = []  # clues the hint button pointed at
var wrong_marks := 0
var attempts := 0
var last_verdict: Dictionary = {}
## Show the clip description under real footage too (debug). Placeholder clips always show it.
var debug_captions := false


func start_case(path: String = DEFAULT_CASE) -> bool:
	case_data = CaseData.load_from_file(path)
	case_id = case_data.id
	found_clues.clear()
	found_at.clear()
	clue_photos.clear()
	viewed_clips.clear()
	hint_clips.clear()
	hinted_clues.clear()
	wrong_marks = 0
	attempts = 0
	last_verdict = {}
	if not case_data.is_valid():
		push_error("Case failed to load: %s" % "\n".join(case_data.load_errors))
		return false
	Analytics.log_event("case_start", {"case_id": case_id})
	return true


## Snapshot for an evidence card: the captured frame, else the camera keyframe.
func clue_photo(clue_id: String) -> Texture2D:
	if clue_photos.has(clue_id):
		return clue_photos[clue_id]
	var clip := case_data.clip_by_id(str(case_data.clue(clue_id).get("clip", "")))
	var kf := case_data.keyframe_path(str(clip.get("camera", "")))
	return load(kf) if kf != "" else null


func mark_viewed(clip: Dictionary) -> void:
	viewed_clips[str(clip.get("id", ""))] = true


## Player tapped "mark anomaly" at time t (seconds) in clip.
## Returns {"status": "new"|"already"|"none", "clue": clue id or ""}.
func mark(clip: Dictionary, t: float) -> Dictionary:
	for a in clip.get("anomalies", []):
		if t >= float(a.get("start", 0.0)) and t <= float(a.get("end", 0.0)):
			var clue_id := str(a.get("clue", ""))
			if found_clues.has(clue_id):
				return {"status": "already", "clue": clue_id}
			found_clues.append(clue_id)
			found_at[clue_id] = t
			Analytics.log_event("clue_found", {"case_id": case_id, "clue_id": clue_id,
				"count": found_clues.size()})
			clue_found.emit(clue_id)
			return {"status": "new", "clue": clue_id}
	wrong_marks += 1
	return {"status": "none", "clue": ""}


func clip_has_found_clue(clip: Dictionary) -> bool:
	for a in clip.get("anomalies", []):
		if found_clues.has(str(a.get("clue", ""))):
			return true
	return false


func submit_report(answers: Dictionary, evidence: Dictionary) -> Dictionary:
	attempts += 1
	last_verdict = Verdict.evaluate(case_data, answers, evidence)
	Analytics.log_event("report_submit", {"case_id": case_id,
		"result": str(last_verdict.get("result", "")),
		"correct": str(last_verdict.get("result", "")) == "correct", "attempt": attempts})
	for clip_id in last_verdict.get("hint_clips", []):
		if not hint_clips.has(str(clip_id)):
			hint_clips.append(str(clip_id))
	hints_changed.emit()
	return last_verdict


## Hint button: the clue to point at next ("" when nothing is left to find).
func next_hint_clue() -> String:
	return Hint.next_clue(case_data, found_clues, hinted_clues)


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
	hints_changed.emit()
	return clip
