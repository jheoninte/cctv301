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

	var v := UiKit.vbox(18)
	var m := UiKit.margin(v, 48)
	m.offset_top = MONITOR_TOP + 405 + 40
	m.add_theme_constant_override("margin_bottom", 28 + int(UiKit.safe_insets().y))
	add_child(m)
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
	var start := UiKit.button(UiText.t("start"), 100)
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
	var sound := UiKit.button("", 64)
	sound.name = "SoundButton"
	sound.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound.add_theme_color_override("font_color", UiKit.TEXT_DIM)
	var refresh := func(): sound.text = UiText.t("sound_on" if Settings.sound_on else "sound_off")
	refresh.call()
	sound.pressed.connect(func():
		Settings.set_sound_on(not Settings.sound_on)
		refresh.call())
	row.add_child(sound)
	var vib := UiKit.button("", 64)
	vib.name = "HapticsButton"
	vib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vib.add_theme_color_override("font_color", UiKit.TEXT_DIM)
	var refresh_vib := func(): vib.text = UiText.t("haptics_on" if Settings.haptics_on else "haptics_off")
	refresh_vib.call()
	vib.pressed.connect(func():
		Settings.set_haptics_on(not Settings.haptics_on)
		refresh_vib.call()
		Haptics.play("shutter"))
	row.add_child(vib)
	for b in [pro, sound, vib]:
		b.add_theme_font_size_override("font_size", 22)
	var copy := UiKit.label(UiText.t("copyright"), 18, Color(UiKit.TEXT_DIM, 0.75), false)
	copy.name = "Copyright"
	copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(copy)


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
	navigate.emit("cases")
