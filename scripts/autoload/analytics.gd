extends Node
## Autoload "Analytics": game events to Firebase Analytics on iOS.
##
## Talks to the "Firebase" singleton of our iOS plugin (ios/plugins/firebase,
## Firebase SDK linked through Swift Package Manager). Everywhere else (editor,
## desktop, Android, tests) log_event() does nothing except, in debug builds,
## keep the last events in `recent` so tests can check them.
## No game text or personal data goes into events: only ids, counts and flags.

const MAX_RECENT := 50

var recent: Array[Dictionary] = []  # debug builds: [{"name": ..., "params": {...}}]
var _fb: Object = null


func _ready() -> void:
	if Engine.has_singleton("Firebase"):
		_fb = Engine.get_singleton("Firebase")


func enabled() -> bool:
	return _fb != null and bool(_fb.is_configured())


## Firebase rules: 1-40 chars, letters/digits/underscore, starts with a letter.
static func valid_name(event_name: String) -> bool:
	if event_name.is_empty() or event_name.length() > 40:
		return false
	var re := RegEx.create_from_string("^[A-Za-z][A-Za-z0-9_]*$")
	return re.search(event_name) != null


func log_event(event_name: String, params: Dictionary = {}) -> void:
	if not valid_name(event_name):
		push_warning("Analytics: bad event name %s" % event_name)
		return
	var clean := {}
	for k in params:
		var v = params[k]
		if typeof(v) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
			clean[str(k)] = int(v) if typeof(v) == TYPE_BOOL else v
		else:
			clean[str(k)] = str(v).left(100)
	if OS.is_debug_build():
		recent.append({"name": event_name, "params": clean})
		if recent.size() > MAX_RECENT:
			recent.pop_front()
	if enabled():
		_fb.log_event(event_name, clean)


## Ads personalization signals follow the App Tracking Transparency answer.
func set_ad_personalization(allowed: bool) -> void:
	if enabled():
		_fb.set_ad_personalization(allowed)


## Test helper: the last logged event with this name, or {}.
func last(event_name: String) -> Dictionary:
	for i in range(recent.size() - 1, -1, -1):
		if recent[i]["name"] == event_name:
			return recent[i]
	return {}
