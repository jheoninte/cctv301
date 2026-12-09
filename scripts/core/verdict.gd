class_name Verdict
extends RefCounted
## Pure report evaluation. No scene access, so it is easy to unit test.
## Results: "correct", "partial", "partial_evidence", "wrong".


## answers: question id -> option id
## evidence: question id -> clue id the player attached
static func evaluate(case_data: CaseData, answers: Dictionary, evidence: Dictionary) -> Dictionary:
	var solution: Dictionary = case_data.raw.get("solution", {})
	var expected: Dictionary = solution.get("answers", {})
	var result := "correct"

	var wrong_if: Dictionary = solution.get("wrong_if", {})
	for qid in wrong_if:
		if str(answers.get(qid, "")) == str(wrong_if[qid]):
			result = "wrong"

	if result == "correct":
		for qid in expected:
			if str(answers.get(qid, "")) != str(expected[qid]):
				result = "partial"

	if result == "correct":
		var valid: Dictionary = solution.get("evidence", {})
		for qid in valid:
			var picked := str(evidence.get(qid, ""))
			var allowed: Array = valid[qid]
			if not allowed.has(picked):
				result = "partial_evidence"

	var verdict_text: Dictionary = case_data.raw.get("verdicts", {}).get(result, {})
	var hints: Array = case_data.raw.get("hints", {}).get(result, [])
	return {
		"result": result,
		"title": str(verdict_text.get("title", result)),
		"text": str(verdict_text.get("text", "")),
		"hint_clips": hints.duplicate(),
	}
