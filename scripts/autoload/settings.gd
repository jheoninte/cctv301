extends Node
## Player settings kept between launches (user://settings.cfg).

const PATH := "user://settings.cfg"

var sound_on := true
var tutorial_done := false

var _cfg := ConfigFile.new()


func _ready() -> void:
	if _cfg.load(PATH) == OK:
		sound_on = bool(_cfg.get_value("audio", "sound_on", true))
		tutorial_done = bool(_cfg.get_value("progress", "tutorial_done", false))
	_apply()


func set_sound_on(on: bool) -> void:
	sound_on = on
	_apply()
	save()


func set_tutorial_done(done: bool = true) -> void:
	tutorial_done = done
	save()


func save() -> void:
	_cfg.set_value("audio", "sound_on", sound_on)
	_cfg.set_value("progress", "tutorial_done", tutorial_done)
	_cfg.save(PATH)


func _apply() -> void:
	# Mutes everything, video sound included.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not sound_on)
