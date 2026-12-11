extends Node
## Player settings kept between launches (user://settings.cfg).

const PATH := "user://settings.cfg"

var sound_on := true
var haptics_on := true
var bgm_volume := 1.0  # 0..1, music bus
var se_volume := 1.0  # 0..1, effects bus (UI sounds; footage sound stays on Master)
var text_size := 0  # 0 標準, 1 大 (see UiKit.TEXT_SCALES)
var animate_accept_glow := true
var language := ""  # "" = follow the OS (read early by L10n.setup)
var tutorial_done := false
var report_tutorial_done := false
var prologue_seen := false
var solved: Dictionary = {}  # case id -> true
var ranks: Dictionary = {}  # case id -> best rank "S" | "A" | "B"
var review_asked: Array = []  # case ids after which the review prompt was shown (Review.ASK_AFTER)

var _cfg := ConfigFile.new()


func _ready() -> void:
	if _cfg.load(PATH) == OK:
		sound_on = bool(_cfg.get_value("audio", "sound_on", true))
		haptics_on = bool(_cfg.get_value("audio", "haptics_on", true))
		bgm_volume = clampf(float(_cfg.get_value("audio", "bgm_volume", 1.0)), 0.0, 1.0)
		se_volume = clampf(float(_cfg.get_value("audio", "se_volume", 1.0)), 0.0, 1.0)
		text_size = clampi(int(_cfg.get_value("display", "text_size", 0)), 0, 1)
		animate_accept_glow = bool(_cfg.get_value("display", "animate_accept_glow", true))
		language = str(_cfg.get_value("general", "language", ""))
		tutorial_done = bool(_cfg.get_value("progress", "tutorial_done", false))
		prologue_seen = bool(_cfg.get_value("progress", "prologue_seen", false))
		for c in _cfg.get_value("progress", "solved", []):
			solved[str(c)] = true
		report_tutorial_done = bool(_cfg.get_value("progress", "report_tutorial_done", not solved.is_empty()))
		review_asked = Array(_cfg.get_value("progress", "review_asked", []))
		var saved_ranks = _cfg.get_value("progress", "ranks", {})
		if saved_ranks is Dictionary:
			ranks = saved_ranks
	_apply()


func set_sound_on(on: bool) -> void:
	sound_on = on
	_apply()
	save()


func set_bgm_volume(v: float) -> void:
	bgm_volume = clampf(v, 0.0, 1.0)
	_apply()
	save()


func set_se_volume(v: float) -> void:
	se_volume = clampf(v, 0.0, 1.0)
	_apply()
	save()


func set_text_size(size: int) -> void:
	text_size = clampi(size, 0, 1)
	save()


func set_animate_accept_glow(enabled: bool) -> void:
	animate_accept_glow = enabled
	save()


## "" follows the OS. Takes effect at once for screens built afterwards.
func set_language(code: String) -> void:
	language = code
	save()
	L10n.set_lang(code if code != "" else L10n.pick(OS.get_locale()))
	UiKit.reset_fonts()
	Store.reload_index()


## Forget case progress, ranks and the tutorial (purchases stay).
func reset_progress() -> void:
	solved.clear()
	ranks.clear()
	tutorial_done = false
	report_tutorial_done = false
	save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	var dir := DirAccess.open(GameState.PHOTO_DIR)
	if dir:
		for f in dir.get_files():
			dir.remove(f)


func set_haptics_on(on: bool) -> void:
	haptics_on = on
	save()


func set_tutorial_done(done: bool = true) -> void:
	tutorial_done = done
	save()


func set_report_tutorial_done() -> void:
	report_tutorial_done = true
	save()


func set_prologue_seen(seen: bool = true) -> void:
	prologue_seen = seen
	save()


func set_solved(case_id: String, rank: String = "") -> Error:
	if case_id == "":
		return ERR_INVALID_PARAMETER
	var was_solved := solved.has(case_id)
	var previous_rank := str(ranks.get(case_id, ""))
	solved[case_id] = true
	if rank != "":
		ranks[case_id] = Rank.best(rank, previous_rank)
	var error := save()
	if error != OK:
		if not was_solved:
			solved.erase(case_id)
		if previous_rank.is_empty():
			ranks.erase(case_id)
		else:
			ranks[case_id] = previous_rank
	return error


func save() -> Error:
	_cfg.set_value("audio", "sound_on", sound_on)
	_cfg.set_value("audio", "haptics_on", haptics_on)
	_cfg.set_value("audio", "bgm_volume", bgm_volume)
	_cfg.set_value("audio", "se_volume", se_volume)
	_cfg.set_value("display", "text_size", text_size)
	_cfg.set_value("display", "animate_accept_glow", animate_accept_glow)
	_cfg.set_value("general", "language", language)
	_cfg.set_value("progress", "tutorial_done", tutorial_done)
	_cfg.set_value("progress", "report_tutorial_done", report_tutorial_done)
	_cfg.set_value("progress", "prologue_seen", prologue_seen)
	_cfg.set_value("progress", "solved", solved.keys())
	_cfg.set_value("progress", "ranks", ranks)
	_cfg.set_value("progress", "review_asked", review_asked)
	var temporary := PATH + ".tmp"
	var error := _cfg.save(temporary)
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, PATH)


func _apply() -> void:
	# Mutes everything, video sound included.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not sound_on)
	ensure_buses()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(maxf(bgm_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SE"), linear_to_db(maxf(se_volume, 0.0001)))


## Music and effects buses (created at runtime, both send to Master).
static func ensure_buses() -> void:
	for bus in ["BGM", "SE"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
