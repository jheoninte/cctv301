extends Control
## Root scene: owns the theme and swaps full-screen pages.
## Flow: (first launch: prologue -> briefing) title -> cases -> briefing -> investigation <-> report -> verdict -> (investigation | cases | next briefing | interlude)

const SCREENS := {
	"prologue": preload("res://scripts/ui/prologue_screen.gd"),
	"title": preload("res://scripts/ui/title_screen.gd"),
	"cases": preload("res://scripts/ui/case_select_screen.gd"),
	"briefing": preload("res://scripts/ui/briefing_screen.gd"),
	"investigation": preload("res://scripts/ui/investigation_screen.gd"),
	"report": preload("res://scripts/ui/report_screen.gd"),
	"verdict": preload("res://scripts/ui/verdict_screen.gd"),
	"options": preload("res://scripts/ui/options_screen.gd"),
	"reconstruction": preload("res://scripts/ui/reconstruction_screen.gd"),
	"interlude": preload("res://scripts/ui/interlude_screen.gd"),
	"ending_montage": preload("res://scripts/ui/ending_montage_screen.gd"),
	"ending": preload("res://scripts/ui/ending_screen.gd"),
}

var current: ScreenBase
var current_name := ""
var _veil: ColorRect
var _dark: ColorRect


func _ready() -> void:
	if "--smoke" in OS.get_cmdline_user_args():
		Settings.persist = false
	theme = UiKit.make_theme()
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(ConsoleStyle.add_background(self), bg.get_index() + 1)
	# On iOS the ad consent / tracking popups come first; the prologue (music,
	# typing, haptics) starts only after they are answered.
	if not Ads.consent_done:
		await Ads.consent_finished
	if OS.is_debug_build():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--preview-case="):
				var entry := Store.case_entry(arg.get_slice("=", 1))
				var path := str(entry.get("path", ""))
				if FileAccess.file_exists(path):
					GameState.persist = false
					Settings.persist = false
					if GameState.start_case(path):
						go("briefing")
						return
	var show_prologue := not Settings.prologue_seen or "--prologue" in OS.get_cmdline_user_args()
	go("prologue" if show_prologue else "title")
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args:
		_start_dev_runner("smoke")
	elif "--demo" in args:
		_start_dev_runner("demo")


## The export compiler can turn a literal load path into a preload.
## Resolve these development-only scripts at runtime.
func _start_dev_runner(runner: String) -> void:
	var path := "res://tests/%s_runner.gd" % runner
	if ResourceLoader.exists(path):
		add_child(ResourceLoader.load(path).new())


func go(screen_name: String) -> void:
	if not SCREENS.has(screen_name):
		push_error("Unknown screen: %s" % screen_name)
		return
	if current:
		current.queue_free()
	layout_direction = Control.LAYOUT_DIRECTION_RTL if L10n.current() == L10n.RTL_LANGUAGE else Control.LAYOUT_DIRECTION_LTR
	var from := current_name
	current = SCREENS[screen_name].new()
	current.previous_screen = from
	current_name = screen_name
	current.navigate.connect(go)
	add_child(current)
	if screen_name not in ["ending_montage", "ending"]:
		_transition()
	var recording_date := ""
	if from == "briefing" and screen_name == "investigation":
		var player := current.get("player") as ClipPlayer
		if player:
			recording_date = Time.get_date_string_from_unix_time(player.clock_unix()).replace("-", "/")
	var overlay := Transitions.play(self, from, screen_name, recording_date)
	if screen_name == "verdict":
		var present := Callable(current, "present_result")
		if overlay:
			overlay.tree_exited.connect(present)
		else:
			present.call()


## Brief "channel change" between screens: a dark veil with faint static that clears.
func _transition() -> void:
	if _veil == null:
		_veil = Crt.static_noise()
		_veil.z_index = 100
		add_child(_veil)
		_dark = ColorRect.new()
		_dark.color = Color.BLACK
		_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_dark.z_index = 99
		add_child(_dark)
	var mat := _veil.material as ShaderMaterial
	_dark.modulate.a = 0.85
	var tw := create_tween()
	tw.tween_method(func(a: float): mat.set_shader_parameter("amount", a), 0.25, 0.0, 0.28)
	tw.parallel().tween_property(_dark, "modulate:a", 0.0, 0.3).set_ease(Tween.EASE_OUT)
