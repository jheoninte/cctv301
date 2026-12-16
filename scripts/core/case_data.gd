class_name CaseData
extends RefCounted
## Loads and validates one case definition (data/cases/<id>/case.json).
## Keep all case content in JSON so new cases need no code changes.

const VIDEO_DIR := "res://assets/video/%s/clip_%s.ogv"
const PLACEHOLDER_VIDEO_DIR := "res://assets/video/_placeholder/%s/clip_%s.ogv"
const KEYFRAME_DIR := "res://assets/keyframes/%s/%s.%s"
const NEXT_DAY_PREFIX := "翌"

var raw: Dictionary = {}
var id: String = ""
var title: String = ""
var cameras: Array = []
var slots: Array = []
var clips: Array = []
var clues: Dictionary = {}  # clue id -> clue dict
var load_errors: PackedStringArray = []


static func load_from_file(path: String) -> CaseData:
	var data := CaseData.new()
	if not FileAccess.file_exists(path):
		data.load_errors.append("case file not found: %s" % path)
		return data
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		data.load_errors.append("case file is not a JSON object: %s" % path)
		return data
	L10n.localize_case(parsed)
	data._apply(parsed)
	data.load_errors.append_array(data.validate())
	return data


func is_valid() -> bool:
	return load_errors.is_empty()


func _apply(d: Dictionary) -> void:
	raw = d
	id = str(d.get("id", ""))
	title = str(d.get("title", ""))
	cameras = d.get("cameras", [])
	slots = d.get("slots", [])
	clips = d.get("clips", [])
	# A daytime case ("daytime": true): morning slots are on the case date itself.
	if d.get("daytime", false):
		for clip in clips:
			clip["same_day"] = true
	clues.clear()
	for c in d.get("clues", []):
		clues[str(c.get("id", ""))] = c


## Returns a list of human-readable problems. Empty means OK.
func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	if id.is_empty():
		errors.append("missing id")
	if cameras.is_empty():
		errors.append("no cameras")
	if slots.is_empty():
		errors.append("no slots")
	var camera_ids := {}
	for cam in cameras:
		camera_ids[str(cam.get("id", ""))] = true
	var seen_cells := {}
	var clip_ids := {}
	for clip in clips:
		var cid := str(clip.get("id", ""))
		if clip_ids.has(cid):
			errors.append("duplicate clip id %s" % cid)
		clip_ids[cid] = true
		var cam := str(clip.get("camera", ""))
		if not camera_ids.has(cam):
			errors.append("clip %s: unknown camera %s" % [cid, cam])
		var slot := int(clip.get("slot", -1))
		if slot < 0 or slot >= slots.size():
			errors.append("clip %s: slot %d out of range" % [cid, slot])
		var cell := "%s/%d" % [cam, slot]
		if seen_cells.has(cell):
			errors.append("clip %s: camera/slot %s already used" % [cid, cell])
		seen_cells[cell] = true
		for a in clip.get("anomalies", []):
			var clue_id := str(a.get("clue", ""))
			if not clues.has(clue_id):
				errors.append("clip %s: anomaly refers to unknown clue %s" % [cid, clue_id])
			if float(a.get("start", 0.0)) > float(a.get("end", 0.0)):
				errors.append("clip %s: anomaly %s start > end" % [cid, clue_id])
	var solution: Dictionary = raw.get("solution", {})
	var questions := {}
	for q in raw.get("report", {}).get("questions", []):
		var opts := {}
		for o in q.get("options", []):
			opts[str(o.get("id", ""))] = true
		questions[str(q.get("id", ""))] = opts
	for qid in solution.get("answers", {}):
		if not questions.has(qid):
			errors.append("solution answer for unknown question %s" % qid)
		elif not questions[qid].has(str(solution["answers"][qid])):
			errors.append("solution answer %s is not an option of %s" % [solution["answers"][qid], qid])
	for qid in solution.get("evidence", {}):
		for clue_id in solution["evidence"][qid]:
			if not clues.has(str(clue_id)):
				errors.append("solution evidence %s: unknown clue %s" % [qid, clue_id])
	for result in ["correct", "partial", "partial_evidence", "wrong"]:
		if not raw.get("verdicts", {}).has(result):
			errors.append("missing verdict text: %s" % result)
	return errors


func camera(camera_id: String) -> Dictionary:
	for cam in cameras:
		if str(cam.get("id", "")) == camera_id:
			return cam
	return {}


func clip_at(camera_id: String, slot: int) -> Dictionary:
	for clip in clips:
		if str(clip.get("camera", "")) == camera_id and int(clip.get("slot", -1)) == slot:
			return clip
	return {}


func clip_by_id(clip_id: String) -> Dictionary:
	for clip in clips:
		if str(clip.get("id", "")) == clip_id:
			return clip
	return {}


func clue(clue_id: String) -> Dictionary:
	return clues.get(clue_id, {})


## Where a clue was filmed, e.g. "CAM-01 22:10".
func clue_where(clue_id: String) -> String:
	var clip := clip_by_id(str(clue(clue_id).get("clip", "")))
	if clip.is_empty():
		return ""
	var cam := camera(str(clip.get("camera", "")))
	return "%s %s" % [cam.get("label", ""), slot_display(int(clip.get("slot", -1)), str(cam.get("id", "")))]


## Translate the display label while keeping the raw time for the CCTV clock.
func slot_display(slot: int, camera_id: String = "") -> String:
	var time := slot_time(slot, camera_id)
	if time.begins_with(NEXT_DAY_PREFIX):
		return UiText.t("slot_next_day") % time.trim_prefix(NEXT_DAY_PREFIX)
	return time


func slot_time(slot: int, camera_id: String = "") -> String:
	if slot < 0 or slot >= slots.size():
		return "--:--"
	if not camera_id.is_empty():
		var labels: Array = camera(camera_id).get("slot_labels", [])
		if slot < labels.size():
			return str(labels[slot])
	return str(slots[slot])


## Real clip first, then a generated placeholder clip, else "" (procedural placeholder).
func video_path(clip: Dictionary) -> String:
	if clip.get("no_signal", false) or clip.is_empty():
		return ""
	var clip_id := str(clip.get("id", ""))
	var source_case := str(clip.get("source_case", id))
	var source_clip := str(clip.get("source_clip", clip_id))
	for template in [VIDEO_DIR, PLACEHOLDER_VIDEO_DIR]:
		var p: String = template % [source_case, source_clip]
		if ResourceLoader.exists(p):
			return p
	return ""


func keyframe_path(camera_id: String) -> String:
	for ext in ["png", "jpg", "webp"]:
		var p := KEYFRAME_DIR % [id, camera_id, ext]
		if ResourceLoader.exists(p):
			return p
	return ""
