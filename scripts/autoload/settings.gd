extends Node
## Player settings kept between launches (user://settings.cfg).

const PATH := "user://settings.cfg"

var sound_on := true
var haptics_on := true
var tutorial_done := false
var prologue_seen := false
var solved: Dictionary = {}  # case id -> true

var _cfg := ConfigFile.new()


func _ready() -> void:
	if _cfg.load(PATH) == OK:
		sound_on = bool(_cfg.get_value("audio", "sound_on", true))
		haptics_on = bool(_cfg.get_value("audio", "haptics_on", true))
		tutorial_done = bool(_cfg.get_value("progress", "tutorial_done", false))
		prologue_seen = bool(_cfg.get_value("progress", "prologue_seen", false))
		for c in _cfg.get_value("progress", "solved", []):
			solved[str(c)] = true
	_apply()


func set_sound_on(on: bool) -> void:
	sound_on = on
	_apply()
	save()


func set_haptics_on(on: bool) -> void:
	haptics_on = on
	save()


func set_tutorial_done(done: bool = true) -> void:
	tutorial_done = done
	save()


func set_prologue_seen(seen: bool = true) -> void:
	prologue_seen = seen
	save()


func set_solved(case_id: String) -> void:
	if case_id == "" or solved.has(case_id):
		return
	solved[case_id] = true
	save()


func save() -> void:
	_cfg.set_value("audio", "sound_on", sound_on)
	_cfg.set_value("audio", "haptics_on", haptics_on)
	_cfg.set_value("progress", "tutorial_done", tutorial_done)
	_cfg.set_value("progress", "prologue_seen", prologue_seen)
	_cfg.set_value("progress", "solved", solved.keys())
	_cfg.save(PATH)


func _apply() -> void:
	# Mutes everything, video sound included.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not sound_on)
