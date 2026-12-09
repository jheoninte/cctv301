extends Node
## Phone vibration patterns. No-op on desktop. Turned off with Settings.haptics_on.
## Usage: Haptics.play("shutter")
##
## A pattern is a list of pulses [start_ms, duration_ms, amplitude 0..1].
## Keep pulses short: phones (iOS Core Haptics, Android vibrator) feel 5-60 ms
## pulses as crisp "clicks"; long buzzes feel cheap.

const PATTERNS := {
	# UI
	"tap": [[0, 8, 0.25]],
	"tick": [[0, 5, 0.15]],  # seek bar detent, camera/time switch
	"switch": [[0, 10, 0.3]],
	# Investigation
	"shutter": [[0, 14, 0.9], [70, 30, 0.55]],  # click ... clack
	"miss": [[0, 22, 0.25]],
	"already": [[0, 10, 0.35]],
	# Story beats
	"type": [[0, 4, 0.12]],
	"heartbeat": [[0, 28, 0.8], [230, 22, 0.5]],
	"stinger": [[0, 60, 1.0], [110, 25, 0.6], [230, 18, 0.35], [360, 12, 0.2]],
	"title_card": [[0, 40, 0.7]],
	"static": [[0, 8, 0.4], [40, 8, 0.3], [90, 8, 0.4], [150, 8, 0.2]],
	# Verdict
	"stamp": [[0, 55, 1.0], [80, 15, 0.4]],
	"correct": [[0, 12, 0.4], [120, 12, 0.6], [240, 40, 0.9]],
	"wrong": [[0, 45, 0.7], [180, 60, 0.5]],
}

var _last_ms := {}  # pattern -> last start, to avoid stacking rapid repeats


func play(pattern: String, min_gap_ms: int = 0) -> void:
	if not Settings.haptics_on or not OS.has_feature("mobile"):
		return
	var now := Time.get_ticks_msec()
	if min_gap_ms > 0 and now - int(_last_ms.get(pattern, -100000)) < min_gap_ms:
		return
	_last_ms[pattern] = now
	for p in PATTERNS.get(pattern, []):
		_pulse(int(p[0]), int(p[1]), float(p[2]))


func _pulse(delay_ms: int, dur_ms: int, amp: float) -> void:
	if delay_ms > 0:
		await get_tree().create_timer(delay_ms / 1000.0).timeout
	Input.vibrate_handheld(dur_ms, amp)


## Old helper kept for simple calls.
func tap(ms: int = 30) -> void:
	if ms >= 30:
		play("shutter")
	else:
		play("miss")
