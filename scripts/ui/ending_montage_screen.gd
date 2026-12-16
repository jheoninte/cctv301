extends ScreenBase

const FOOTAGE := "res://assets/video/season01_ending.ogv"
const FOOTAGE_START := 3.6
const CREDIT_START := 26.0
const CLOSING_START := 29.25

var _video: VideoStreamPlayer
var _sequence: Tween
var _finished := false


func _ready() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)

	var frame := AspectRatioContainer.new()
	frame.ratio = 4.0 / 3.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.margin(frame, 24))
	_video = VideoStreamPlayer.new()
	_video.name = "EndingFootage"
	_video.expand = true
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.stream = load(FOOTAGE) as VideoStream
	frame.add_child(_video)

	var line := UiKit.story_label(UiText.t("ending_opening"), 38, UiKit.TEXT)
	line.name = "EndingLine"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.modulate.a = 0.0
	add_child(UiKit.margin(line, 64))

	var credit := UiKit.vbox(4)
	credit.name = "EndingCredit"
	credit.modulate.a = 0.0
	var credit_margin := UiKit.margin(credit, 0)
	credit_margin.anchor_top = 0.76
	credit_margin.anchor_bottom = 0.76
	add_child(credit_margin)
	var role := UiKit.label(UiText.t("ending_credit_role"), 21, UiKit.TEXT_DIM, false)
	role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_child(role)
	var director := UiKit.story_label(UiText.t("ending_credit_name"), 34, UiKit.TEXT, false)
	director.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_child(director)

	var title := UiKit.vbox(8)
	title.name = "EndingTitle"
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.modulate.a = 0.0
	add_child(UiKit.margin(title, 56))
	var serif := L10n.current() in ["ja", "zh_CN", "zh_TW"]
	var logo_font: Font = UiKit.story_font() if serif else UiKit.mono_font()
	var kicker := UiText.t("app_title_kicker")
	var title_text := UiText.t("app_title")
	if kicker != "-" and not kicker.is_empty():
		_add_title_line(title, kicker, 32, logo_font)
	_add_title_line(title, title_text, 76 if title_text.length() <= 5 else 64, logo_font)

	var controls := UiKit.vbox()
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.screen_margin(controls, 32))
	controls.add_child(UiKit.spacer())
	var skip := ConsoleStyle.console_button(UiText.t("skip"))
	skip.name = "SkipEnding"
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip.pressed.connect(_complete)
	controls.add_child(skip)

	Bgm.play("ending", 0.4)
	_sequence = create_tween()
	_sequence.set_trans(Tween.TRANS_SINE)
	_sequence.tween_interval(0.45)
	_sequence.tween_property(line, "modulate:a", 1.0, 1.05)
	_sequence.tween_interval(1.15)
	_sequence.tween_property(line, "modulate:a", 0.0, FOOTAGE_START - 2.65)
	_sequence.tween_callback(_video.play)
	_sequence.tween_interval(CREDIT_START - FOOTAGE_START)
	_sequence.tween_property(credit, "modulate:a", 1.0, 0.65)
	_sequence.tween_interval(1.75)
	_sequence.tween_property(credit, "modulate:a", 0.0, CLOSING_START - CREDIT_START - 2.4)
	_sequence.tween_callback(func():
		_video.hide()
		line.text = L10n.keep_tail(L10n.t("case.case10.epilogue.9", "")))
	_sequence.tween_property(line, "modulate:a", 1.0, 0.55)
	_sequence.tween_interval(2.0)
	_sequence.tween_property(line, "modulate:a", 0.0, 0.45)
	_sequence.tween_property(title, "modulate:a", 1.0, 0.65)
	_sequence.tween_interval(1.35)
	_sequence.tween_property(title, "modulate:a", 0.0, 0.8)
	_sequence.tween_interval(0.65)
	_sequence.tween_callback(_complete)


func _add_title_line(box: VBoxContainer, text: String, font_size: int, font: Font) -> void:
	var label := UiKit.label(text, font_size, UiKit.ACCENT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font:
		label.add_theme_font_override("font", font)
	label.add_theme_constant_override("outline_size", 0)
	box.add_child(label)


func _complete() -> void:
	if _finished:
		return
	_finished = true
	_sequence.kill()
	_video.stop()
	Bgm.stop(0.45)
	navigate.emit("ending")
