extends ScreenBase
## First-launch prologue (about 50 s): an old CCTV monitor replays two moments
## from Case 1, the hooded figure looks up at the camera, then the request arrives.
## First launch leads to the first case. Replays return to the title.

const CASE_PATH := "res://data/cases/case01/case.json"
const MONITOR_TOP := 170.0
const MONITOR_H := 405.0  # 720 x 405 = 16:9
const ACCEPT_GLOW_REST := 0.22
const ACCEPT_GLOW_PEAK := 0.42
const ACCEPT_GLOW_HALF_PERIOD := 1.15
const ACCEPT_GLOW_PULSES := 2

var case_data: CaseData
var monitor: Control
var player: ClipPlayer
var text: Label
var skip_button: Button
var start_button: Button
var _static: ColorRect
var _red: ColorRect
var _header: Label
var _tap_hint: Label
var _done := false
var _skipped := false
var _typing := 0.0  # characters per second while typing; 0 = idle
var _type_acc := 0.0
var _last_tick := 0


func _ready() -> void:
	case_data = CaseData.load_from_file(CASE_PATH)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)

	_header = UiKit.label(UiText.t("pro_terminal"), 20, UiKit.ACCENT.darkened(0.2), false)
	if UiKit.mono_font():
		_header.add_theme_font_override("font", UiKit.mono_font())
	_header.position = Vector2(28, maxf(96.0, UiKit.safe_insets().x + 16.0))
	_header.modulate.a = 0.0
	add_child(_header)

	monitor = Control.new()
	monitor.position = Vector2(0, MONITOR_TOP)
	monitor.size = Vector2(720, MONITOR_H)
	monitor.pivot_offset = monitor.size / 2.0
	monitor.clip_contents = true
	monitor.modulate.a = 0.0
	add_child(monitor)
	player = ClipPlayer.new()
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	monitor.add_child(player)
	monitor.add_child(Crt.scanlines())
	_static = Crt.static_noise()
	monitor.add_child(_static)

	text = UiKit.story_label("", 36, UiKit.TEXT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.position = Vector2(40, MONITOR_TOP + MONITOR_H + 40)
	text.size = Vector2(640, 420)
	if L10n.current() == L10n.RTL_LANGUAGE:
		text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	text.visible_characters = 0
	add_child(text)

	_red = ColorRect.new()
	_red.color = Color(UiKit.ALERT, 0.0)
	_red.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_red)

	skip_button = UiKit.button(UiText.t("skip"), 60)
	skip_button.name = "SkipButton"
	skip_button.add_theme_font_size_override("font_size", 22)
	skip_button.add_theme_color_override("font_color", UiKit.TEXT_DIM)
	skip_button.position = Vector2(500, 24 + UiKit.safe_insets().x)
	skip_button.size = Vector2(196, 60)
	skip_button.pressed.connect(skip)
	add_child(skip_button)

	if previous_screen != "title":
		start_button = UiKit.button(UiText.t("pro_start"), 100)
		start_button.name = "StartCaseButton"
		ConsoleStyle.style_button(start_button,
			ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, ACCEPT_GLOW_REST, Color("#133039")),
			ConsoleStyle.panel(ConsoleStyle.CYAN, ACCEPT_GLOW_PEAK, Color("#1e4853")))
		start_button.add_theme_stylebox_override("focus",
			ConsoleStyle.panel(ConsoleStyle.CYAN, 0.0, Color.TRANSPARENT, 6, 0))
		start_button.position = Vector2(60, 1110)
		start_button.size = Vector2(600, 100)
		start_button.visible = false
		start_button.pressed.connect(_on_start_case)
		add_child(start_button)

	Bgm.play("prologue", 0.5)
	_run.call_deferred()


func _process(delta: float) -> void:
	if _typing > 0.0 and text.visible_characters < text.get_total_character_count():
		_type_acc += delta * _typing
		var n := int(_type_acc)
		if n > 0:
			_type_acc -= n
			text.visible_characters = mini(text.visible_characters + n, text.get_total_character_count())
			if text.visible_characters - _last_tick >= 2:
				_last_tick = text.visible_characters
				Sfx.play("type")
				Haptics.play("type", 60)


## Waits, but returns at once after skip(). Use as: if await _wait(1.0): return
func _wait(sec: float) -> bool:
	if _done:
		return true
	await get_tree().create_timer(sec).timeout
	return _done


func _say(line: String, cps: float = 22.0, color: Color = UiKit.TEXT) -> void:
	text.add_theme_color_override("font_color", color)
	text.text = L10n.keep_tail(line)
	text.visible_characters = 0
	_type_acc = 0.0
	_last_tick = 0
	_typing = cps


func _clear_text(fade: float = 0.4) -> void:
	var tw := create_tween()
	tw.tween_property(text, "modulate:a", 0.0, fade)
	tw.tween_callback(func():
		text.text = ""
		text.modulate.a = 1.0)


func _static_burst(strength: float = 0.9, dur: float = 0.5) -> void:
	Crt.burst(_static, strength, dur)
	Haptics.play("static")


func _show_clip(clip_id: String) -> void:
	var clip := case_data.clip_by_id(clip_id)
	var cam := str(clip.get("camera", ""))
	player.set_clip(clip, case_data.camera(cam), case_data.slot_time(int(clip.get("slot", 0))),
		str(case_data.raw.get("date", "")), case_data.video_path(clip),
		case_data.keyframe_path(cam), false)


func _run() -> void:
	# 1. A dark terminal wakes up.
	if await _wait(0.8): return
	create_tween().tween_property(_header, "modulate:a", 1.0, 0.6)
	_say(UiText.t("pro_1"), 14.0, UiKit.ACCENT)
	if await _wait(2.2): return
	_say(UiText.t("pro_2"))
	if await _wait(3.6): return

	# 2. CAM-02, 23:40: the "courier" leaves a box without knocking.
	_clear_text()
	_show_clip("05")
	player.seek(1.0)
	monitor.modulate.a = 1.0
	_static_burst(1.0, 0.6)
	player.play()
	if await _wait(0.8): return
	_say(UiText.t("pro_3"), 20.0)
	if await _wait(5.6): return

	# 3. CAM-01, 03:10: the hooded figure leaves... and looks up.
	_static_burst(1.0, 0.5)
	_clear_text(0.2)
	_show_clip("13")
	player.seek(1.6)
	player.play()
	if await _wait(0.6): return
	_say(UiText.t("pro_4"), 24.0)
	if await _wait(0.55): return
	player.pause()
	if await _wait(0.85): return
	_say(UiText.t("pro_5"), 8.0, UiKit.TEXT_DIM)
	Sfx.play("thump")
	Haptics.play("heartbeat")
	if await _wait(0.7): return
	Sfx.play("stinger")
	Haptics.play("stinger")
	_glitch()
	# Push in on the face inside the monitor frame (the frame clips), so the
	# shoes and bag that are Case 1 clues stay out of the close-up.
	player.pivot_offset = Vector2(720 * 0.58, MONITOR_H * 0.41)
	create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT) \
		.tween_property(player, "scale", Vector2(2.3, 2.3), 0.9)
	_say(UiText.t("pro_6"), 30.0, UiKit.ALERT)
	if await _wait(3.0): return

	# 4. Signal lost. The request.
	_static_burst(1.0, 1.2)
	var out := create_tween()
	out.tween_interval(0.6)
	out.tween_property(monitor, "modulate:a", 0.0, 0.6)
	_clear_text(0.3)
	if await _wait(1.3): return
	player.pause()
	_say(UiText.t("pro_7"))
	if await _wait(3.4): return
	_say(UiText.t("pro_8"))
	if await _wait(3.0): return
	_say(UiText.t("pro_9"), 18.0, UiKit.ACCENT)
	if await _wait(4.2): return
	_finish()


func _glitch() -> void:
	_red.color.a = 0.35
	create_tween().tween_property(_red, "color:a", 0.0, 0.5)
	var tw := create_tween()
	for i in 6:
		tw.tween_property(monitor, "position:x", randf_range(-18.0, 18.0), 0.035)
	tw.tween_property(monitor, "position:x", 0.0, 0.05)


func skip() -> void:
	if _done:
		return
	Sfx.play("click")
	Analytics.log_event("prologue_skip")
	_skipped = true
	_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	skip_button.visible = false
	player.pause()
	monitor.modulate.a = 0.0
	_red.color.a = 0.0
	text.modulate.a = 1.0
	_say(UiText.t("pro_10"), 30.0)
	if not _skipped:
		Analytics.log_event("prologue_complete")
	Settings.set_prologue_seen()
	if previous_screen == "title":
		if _skipped:
			navigate.emit("title")
		else:
			# Let the final line finish typing before fading back to the title.
			var reading_time := float(text.get_total_character_count()) / 30.0 + 1.2
			var outro := create_tween()
			outro.tween_property(text, "modulate:a", 0.0, 0.35).set_delay(maxf(2.8, reading_time))
			outro.tween_callback(func(): navigate.emit("title"))
		return
	start_button.visible = true
	start_button.modulate.a = 0.0
	var reveal := create_tween()
	reveal.tween_property(start_button, "modulate:a", 1.0, 0.8).set_delay(1.2)
	reveal.tween_callback(_pulse_accept_glow)


func _pulse_accept_glow() -> void:
	var normal := start_button.get_theme_stylebox("normal") as StyleBoxFlat
	var hover := start_button.get_theme_stylebox("hover") as StyleBoxFlat
	var rest := Color(ConsoleStyle.CYAN_DIM, ACCEPT_GLOW_REST)
	var peak := Color(ConsoleStyle.CYAN, ACCEPT_GLOW_PEAK)
	var pulse := create_tween().set_loops(ACCEPT_GLOW_PULSES)
	pulse.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(normal, "shadow_color", peak, ACCEPT_GLOW_HALF_PERIOD)
	pulse.parallel().tween_property(hover, "shadow_color", peak, ACCEPT_GLOW_HALF_PERIOD)
	pulse.tween_property(normal, "shadow_color", rest, ACCEPT_GLOW_HALF_PERIOD)
	pulse.parallel().tween_property(hover, "shadow_color", rest, ACCEPT_GLOW_HALF_PERIOD)


func _on_start_case() -> void:
	if previous_screen == "title":
		return
	Sfx.play("click")
	if GameState.start_case(CASE_PATH):
		navigate.emit("briefing")
	else:
		navigate.emit("title")
