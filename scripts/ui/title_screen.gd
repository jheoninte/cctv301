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


func _on_start() -> void:
	if GameState.start_case():
		navigate.emit("briefing")
