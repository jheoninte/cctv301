extends Node
const INDEX_PATH := "res://data/cases/index.json"

var cases: Array = []  # from index.json
var acts: Array = []  # from index.json: {act, label, name}
func _ready() -> void:
	_load_index()
## After a language change: titles in the case list follow the new language.
func reload_index() -> void:
	_load_index()


func _load_index() -> void:
	var f := FileAccess.open(INDEX_PATH, FileAccess.READ)
	if f == null:
		push_error("Missing %s" % INDEX_PATH)
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Bad %s" % INDEX_PATH)
		return
	L10n.localize_index(d)
	cases = d.get("cases", [])
	acts = d.get("acts", [])


## The case entry for an id ({} if unknown).
func case_entry(id: String) -> Dictionary:
	for e in cases:
		if str(e.get("id", "")) == id:
			return e
	return {}


## Act number of a case (1 when the index has no acts).
func act_of(id: String) -> int:
	return int(case_entry(id).get("act", 1))


## {act, label, name} for an act number ({} if unknown).
func act_info(act: int) -> Dictionary:
	for a in acts:
		if int(a.get("act", 0)) == act:
			return a
	return {}


## The first case the player can open now and has not solved ({} if none).
func next_open_case() -> Dictionary:
	for e in cases:
		if not Settings.solved.has(str(e.get("id", ""))):
			return e if case_unlocked(e) and case_installed(e) else {}
	return {}


## A case can be played when its file exists and the case before it is solved.
## A case marked "wip" in index.json (footage not finished) stays 準備中 in release
## builds; run with `-- --wip` to play it during development.
func case_installed(entry: Dictionary) -> bool:
	if entry.get("wip", false) and not OS.get_cmdline_user_args().has("--wip"):
		return false
	return FileAccess.file_exists(str(entry.get("path", "")))


func case_unlocked(entry: Dictionary) -> bool:
	var i := -1
	for j in cases.size():
		if str(cases[j].get("id", "")) == str(entry.get("id", "")):
			i = j
	if i <= 0:
		return true
	return Settings.solved.has(str(cases[i - 1].get("id", "")))
