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


static func next_clue(case_data: CaseData, found: Array, hinted: Array = [], starred_clips: Array = []) -> String:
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


static func _add(list: Array[String], id: String, found: Array) -> void:
	if not found.has(id) and not list.has(id):
		list.append(id)
