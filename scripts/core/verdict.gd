class_name Verdict
extends RefCounted
## Pure report evaluation. No scene access, so it is easy to unit test.
## Results: "correct", "partial", "partial_evidence", "wrong".
##
## Each question takes an answer and EVIDENCE_PICKS supporting clues (fewer
## when the solution only accepts fewer). Every pick must be one the solution
## accepts for that question, and the same clue cannot be used twice.

const EVIDENCE_PICKS := 2


## How many clues the report asks for on this question.
static func picks_needed(case_data: CaseData, qid: String) -> int:
	var allowed: Array = case_data.raw.get("solution", {}).get("evidence", {}).get(qid, [])
	return clampi(allowed.size(), 1, EVIDENCE_PICKS)


## A saved / submitted evidence value as a list of clue ids ("" dropped).
## Older saves hold one id as a String.
static func picks(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for v in value:
			if str(v) != "":
				out.append(str(v))
	elif str(value) != "":
		out.append(str(value))
	return out


## answers: question id -> option id
## evidence: question id -> Array of clue ids (or one clue id)
static func evaluate(case_data: CaseData, answers: Dictionary, evidence: Dictionary) -> Dictionary:
	var solution: Dictionary = case_data.raw.get("solution", {})
	var expected: Dictionary = solution.get("answers", {})
	var result := "correct"
	var missed := {}  # the first question answered wrong (for its own hint text)

	var wrong_if: Dictionary = solution.get("wrong_if", {})
	for qid in wrong_if:
		if str(answers.get(qid, "")) == str(wrong_if[qid]):
			result = "wrong"

	# Every question answered wrong (not only the first), in report order.
	var wrong_qs: Array[String] = []
	var questions: Array = case_data.raw.get("report", {}).get("questions", [])
	if result == "correct":
		for q in questions:
			var qid := str(q.get("id", ""))
			if expected.has(qid) and str(answers.get(qid, "")) != str(expected[qid]):
				wrong_qs.append(qid)
				if missed.is_empty():
					missed = q
		if not wrong_qs.is_empty():
			result = "partial"

	# Answers all right: which questions are not backed by their clues.
	var weak_qs: Array[String] = []
	var bad_picks := {}  # question id -> picked clues that do not back it (or picked twice)
	if result == "correct":
		var valid: Dictionary = solution.get("evidence", {})
		for q in questions:
			var qid := str(q.get("id", ""))
			if not valid.has(qid):
				continue
			var picked := picks(evidence.get(qid, []))
			var allowed: Array = valid[qid]
			var unique := {}
			for p in picked:
				unique[p] = true
			var ok := picked.size() >= picks_needed(case_data, qid) and unique.size() == picked.size()
			var bad: Array[String] = []
			for p in picked:
				if not allowed.has(p) or bad.has(p):
					ok = false
					bad.append(p)
			if not bad.is_empty():
				bad_picks[qid] = bad
			if not ok:
				weak_qs.append(qid)
		if not weak_qs.is_empty():
			result = "partial_evidence"

	var verdict_text: Dictionary = case_data.raw.get("verdicts", {}).get(result, {})
	var hints: Array = case_data.raw.get("hints", {}).get(result, [])
	var text := str(verdict_text.get("text", ""))
	# Each wrong question can say what was missed, and where to look again.
	var misses := {}  # question id -> its own advice
	var evidence_misses := {}
	var q_hints: Array = []
	for q in questions:
		var qid := str(q.get("id", ""))
		if weak_qs.has(qid) and not str(q.get("evidence_miss", "")).is_empty():
			evidence_misses[qid] = str(q["evidence_miss"])
		if not wrong_qs.has(qid):
			continue
		if str(q.get("miss", "")) != "":
			misses[qid] = str(q["miss"])
		for clip in q.get("hint_clips", []):
			if not q_hints.has(str(clip)):
				q_hints.append(str(clip))
	if not missed.is_empty() and str(missed.get("miss", "")) != "":
		text = str(missed["miss"])
	if not q_hints.is_empty():
		hints = q_hints
	return {
		"result": result,
		"title": str(verdict_text.get("title", result)),
		"text": text,
		"hint_clips": hints.duplicate(),
		"wrong_questions": wrong_qs,
		"weak_questions": weak_qs,
		"misses": misses,
		"evidence_misses": evidence_misses,
		"bad_picks": bad_picks,
		"question_count": questions.size(),
	}


## The right answer's label for a question ("" if unknown).
static func answer_label(case_data: CaseData, qid: String) -> String:
	var expected := str(case_data.raw.get("solution", {}).get("answers", {}).get(qid, ""))
	for q in case_data.raw.get("report", {}).get("questions", []):
		if str(q.get("id", "")) == qid:
			for o in q.get("options", []):
				if str(o.get("id", "")) == expected:
					return str(o.get("label", ""))
	return ""


## The prompt of a report question, for naming it on the verdict.
static func question_prompt(case_data: CaseData, qid: String) -> String:
	for q in case_data.raw.get("report", {}).get("questions", []):
		if str(q.get("id", "")) == qid:
			return str(q.get("prompt", ""))
	return ""
