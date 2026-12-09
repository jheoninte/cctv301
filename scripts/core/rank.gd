class_name Rank
extends RefCounted
## Case rank shown when a case is solved. S: first report, almost no wrong marks.

const ORDER := ["B", "A", "S"]


static func compute(attempts: int, wrong_marks: int) -> String:
	if attempts <= 1 and wrong_marks <= 2:
		return "S"
	if attempts <= 2 and wrong_marks <= 6:
		return "A"
	return "B"


## The better of two ranks ("" counts as no rank).
static func best(a: String, b: String) -> String:
	return a if ORDER.find(a) >= ORDER.find(b) else b
