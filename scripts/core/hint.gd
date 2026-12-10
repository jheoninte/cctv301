class_name Hint
extends RefCounted
## Picks the clue a "hint" should point at. Pure logic, no scene access.
##
## The solution lists, per question, the clues that count as valid evidence.
## A hint goes to a clue the player has not found yet, preferring:
##   1. a question that still lacks the clues its report asks for (two each),
##   2. a clue that was not hinted before and whose clip has no ★ yet
##      (a ★ from a wrong report already points there for free),
##   3. the order the clues are listed in the solution.
## Returns "" when every clue the solution can use has been found.
##
## focus: questions the last report got wrong. Their clues come first, and when
## the player already has them all, the hint points back at one of them (the
## footage was found but read wrong) instead of somewhere unrelated.


static func next_clue(case_data: CaseData, found: Array, hinted: Array = [], starred_clips: Array = [], focus: Array = []) -> String:
	var evidence_all: Dictionary = case_data.raw.get("solution", {}).get("evidence", {})
	for qid in focus:
		var unfound: Array[String] = []
		var rewatch: Array[String] = []
		for clue_id in evidence_all.get(qid, []):
			var id := str(clue_id)
			if not found.has(id):
				unfound.append(id)
			elif not hinted.has(id):
				rewatch.append(id)
		for id in unfound:
			if not hinted.has(id):
				return id
		if not unfound.is_empty():
			return unfound[0]
		if not rewatch.is_empty():
			return rewatch[0]
	return _next_any(case_data, found, hinted, starred_clips)


## The focus question a hinted clue answers ("" if none).
static func focus_question(case_data: CaseData, clue_id: String, focus: Array) -> String:
	var evidence: Dictionary = case_data.raw.get("solution", {}).get("evidence", {})
	for qid in focus:
		if (evidence.get(qid, []) as Array).has(clue_id):
			return str(qid)
	return ""


static func _next_any(case_data: CaseData, found: Array, hinted: Array, starred_clips: Array) -> String:
	var evidence: Dictionary = case_data.raw.get("solution", {}).get("evidence", {})
	var missing: Array[String] = []  # questions still short of valid clues
	var all_valid: Array[String] = []
	for qid in evidence:
		var have := 0
		for clue_id in evidence[qid]:
			var id := str(clue_id)
			if found.has(id):
				have += 1
			if not all_valid.has(id):
				all_valid.append(id)
		if have < Verdict.picks_needed(case_data, str(qid)):
			missing.append(str(qid))

	var candidates: Array[String] = []
	for qid in missing:
		for clue_id in evidence[qid]:
			_add(candidates, str(clue_id), found)
	for id in all_valid:
		_add(candidates, id, found)

	for id in candidates:
		var clip := str(case_data.clue(id).get("clip", ""))
		if not hinted.has(id) and not starred_clips.has(clip):
			return id
	for id in candidates:
		if not hinted.has(id):
			return id
	return candidates[0] if not candidates.is_empty() else ""


## Clues that back some answer (everything else on the board is a decoy).
static func real_clues(case_data: CaseData) -> Array[String]:
	var out: Array[String] = []
	var evidence: Dictionary = case_data.raw.get("solution", {}).get("evidence", {})
	for qid in evidence:
		for clue_id in evidence[qid]:
			if not out.has(str(clue_id)):
				out.append(str(clue_id))
	return out


static func _add(list: Array[String], id: String, found: Array) -> void:
	if not found.has(id) and not list.has(id):
		list.append(id)
