extends ScreenBase
## Title: a live CCTV monitor cycling through quiet moments of Case 1, under the logo.

const CASE_PATH := "res://data/cases/case01/case.json"
## Clips shown on the title monitor, in order (muted, looping).
const LOOP_CLIPS := ["16", "08", "15", "11"]
const MONITOR_TOP := 150.0

var monitor: Control
var player: ClipPlayer
var _static: ColorRect
var _case: CaseData
var _loop_i := 0
var _continue: Dictionary = {}  # next case to open from the main button ({} = case files)


func _ready() -> void:
	Bgm.play("title")
	_case = CaseData.load_from_file(CASE_PATH)

	monitor = Control.new()
	monitor.position = Vector2(0, MONITOR_TOP)
	monitor.size = Vector2(720, 405)
	monitor.clip_contents = true
	add_child(monitor)
	player = ClipPlayer.new()
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.set_muted(true)
	player.finished.connect(_next_clip)
	monitor.add_child(player)
	monitor.add_child(Crt.scanlines())
	_static = Crt.static_noise()
	monitor.add_child(_static)
	_next_clip()

	var lower := UiKit.vbox(18)
	var m := UiKit.margin(lower, 0)
	m.offset_top = MONITOR_TOP + 405 + 40
	m.add_theme_constant_override("margin_top", 48)
	m.add_theme_constant_override("margin_bottom", 28 + int(UiKit.safe_insets().y))
	add_child(m)
	var scroll := UiKit.vertical_scroll()
	scroll.follow_focus = true
	lower.add_child(scroll)
	var v := UiKit.vbox(18)
	# Keep the horizontal padding inside the scroll clip so the angled button can glow into it.
	var content := UiKit.margin(v, 0)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	var copyright := UiKit.margin(UiKit.copyright_label(), 0)
	lower.add_child(copyright)
	for inset in [content, copyright]:
		inset.add_theme_constant_override("margin_left", 48)
		inset.add_theme_constant_override("margin_right", 48)
	# Logo: small kicker over the room number. Japanese and Chinese use the
	# mincho story font ("CCTV" is not an everyday word in Japan); Korean and
	# English keep the monospace monitor look. A kicker of "-" means none.
	var serif := L10n.current() in ["ja", "zh_CN", "zh_TW"]
	var logo_font: Font = UiKit.story_font() if serif else UiKit.mono_font()
	var kicker := UiText.t("app_title_kicker")
	if kicker != "-" and kicker != "":
		var k := UiKit.label(kicker, 40, UiKit.ACCENT)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if logo_font:
			k.add_theme_font_override("font", logo_font)
		k.add_theme_constant_override("outline_size", 0)
		v.add_child(k)
	var title_text := UiText.t("app_title")
	var t := UiKit.label(title_text, 96 if title_text.length() <= 5 else 84, UiKit.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if logo_font:
		t.add_theme_font_override("font", logo_font)
	t.add_theme_constant_override("outline_size", 0)
	v.add_child(t)
	var s := UiKit.story_label(UiText.t("app_subtitle"), 28, UiKit.TEXT_DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	v.add_child(UiKit.spacer())
	# After the first solve, the main button goes straight on to the next case.
	var nxt := Store.next_open_case()
	_continue = nxt if not Settings.solved.is_empty() else {}
	var start_text := UiText.t("start")
	if not _continue.is_empty():
		start_text = UiText.t("continue_case") % str(_continue.get("number", ""))
	var start := UiKit.button(start_text, 100)
	ConsoleStyle.primary(start, "search")
	start.name = "StartButton"
	start.pressed.connect(_on_start)
	v.add_child(start)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var pro := UiKit.button(UiText.t("prologue"), 64)
	pro.name = "PrologueButton"
	pro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pro.add_theme_color_override("font_color", UiKit.TEXT_DIM)
	pro.pressed.connect(func():
		Sfx.play("click")
		navigate.emit("prologue"))
	row.add_child(pro)
	var opts := UiKit.button(UiText.t("options"), 64)
	opts.name = "OptionsButton"
	opts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts.add_theme_color_override("font_color", UiKit.TEXT_DIM)
	opts.pressed.connect(func():
		Sfx.play("click")
		load("res://scripts/ui/options_screen.gd").return_to = "title"
		navigate.emit("options"))
	row.add_child(opts)
	for b in [pro, opts]:
		b.add_theme_font_size_override("font_size", 22)


func _next_clip() -> void:
	if _case == null or not _case.is_valid():
		return
	var clip := _case.clip_by_id(LOOP_CLIPS[_loop_i % LOOP_CLIPS.size()])
	_loop_i += 1
	var cam := str(clip.get("camera", ""))
	player.set_clip(clip, _case.camera(cam), _case.slot_time(int(clip.get("slot", 0))),
		str(_case.raw.get("date", "")), _case.video_path(clip), _case.keyframe_path(cam), false)
	player.play()
	if _loop_i > 1:
		# Quiet switch: no static sound on the title, just the picture.
		var mat := _static.material as ShaderMaterial
		mat.set_shader_parameter("amount", 0.8)
		create_tween().tween_method(func(a: float): mat.set_shader_parameter("amount", a), 0.8, 0.0, 0.4)


func _on_start() -> void:
	if not _continue.is_empty() and GameState.start_case(str(_continue["path"])):
		navigate.emit("briefing")
	else:
		navigate.emit("cases")
