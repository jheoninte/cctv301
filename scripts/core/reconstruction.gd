class_name Reconstruction
extends RefCounted
## 「事件の再構成」: after a case is solved, the key moments replay in time
## order, one clip per step, with a line saying what really happened there.
## Data: case.json "reconstruction": [{"clip": "01", "at": 1.5, "text": "..."}]


static func has_steps(c: CaseData) -> bool:
	return c != null and not steps(c).is_empty()


## Valid steps only (a step whose clip is missing is skipped).
static func steps(c: CaseData) -> Array:
	var out := []
	for s in c.raw.get("reconstruction", []):
		if s is Dictionary and not c.clip_by_id(str(s.get("clip", ""))).is_empty():
			out.append(s)
	return out
