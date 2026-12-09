extends ScreenBase


func _ready() -> void:
	var v := UiKit.vbox(24)
	add_child(UiKit.margin(v, 48))
	v.add_child(UiKit.spacer())
	var t := UiKit.label(UiText.t("app_title"), 72, UiKit.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := UiKit.label(UiText.t("app_subtitle"), 26, UiKit.TEXT_DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	v.add_child(UiKit.spacer())
	var start := UiKit.button(UiText.t("start"), 100)
	start.name = "StartButton"
	start.pressed.connect(_on_start)
	v.add_child(start)
	var sound := UiKit.button("", 64)
	sound.name = "SoundButton"
	sound.add_theme_color_override("font_color", UiKit.TEXT_DIM)
	var refresh := func(): sound.text = UiText.t("sound_on" if Settings.sound_on else "sound_off")
	refresh.call()
	sound.pressed.connect(func():
		Settings.set_sound_on(not Settings.sound_on)
		refresh.call())
	v.add_child(sound)


func _on_start() -> void:
	if GameState.start_case():
		navigate.emit("briefing")
