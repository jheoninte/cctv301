extends ScreenBase


func _ready() -> void:
	var c := GameState.case_data
	var v := UiKit.vbox(20)
	add_child(UiKit.margin(v, 40))
	v.add_child(UiKit.label(str(c.raw.get("subtitle", "")), 24, UiKit.ACCENT))
	v.add_child(UiKit.story_label(c.title, 48))
	v.add_child(UiKit.label(UiText.t("briefing_header"), 24, UiKit.TEXT_DIM))
	var panel := PanelContainer.new()
	var lines := UiKit.vbox(14)
	panel.add_child(lines)
	for line in c.raw.get("briefing", []):
		lines.add_child(UiKit.story_label(str(line), 28))
	v.add_child(panel)
	v.add_child(UiKit.spacer())
	var go_btn := UiKit.button(UiText.t("go_footage"), 100)
	go_btn.name = "GoButton"
	go_btn.pressed.connect(func(): navigate.emit("investigation"))
	v.add_child(go_btn)
