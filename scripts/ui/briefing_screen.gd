extends ScreenBase


func _ready() -> void:
	var c := GameState.case_data
	var v := UiKit.vbox(20)
	add_child(UiKit.screen_margin(v, 40))
	v.add_child(UiKit.label(str(c.raw.get("subtitle", "")), 24, UiKit.ACCENT))
	v.add_child(UiKit.story_label(c.title, 48))
	v.add_child(UiKit.label(UiText.t("briefing_header"), 24, UiKit.TEXT_DIM))
	var panel := PanelContainer.new()
	var lines := UiKit.vbox(14)
	panel.add_child(lines)
	for line in c.raw.get("briefing", []):
		lines.add_child(UiKit.story_label(str(line), 28))
	v.add_child(panel)
	# How the rank is decided, so players know wrong marks count.
	var rule := UiKit.label(UiText.t("rank_rule"), 22, UiKit.TEXT_DIM)
	rule.name = "RankRule"
	v.add_child(rule)
	v.add_child(UiKit.spacer())
	var go_btn := UiKit.button(UiText.t("go_footage"), 100)
	ConsoleStyle.primary(go_btn, "camera")
	go_btn.name = "GoButton"
	go_btn.pressed.connect(func(): navigate.emit("investigation"))
	v.add_child(go_btn)
	_title_card(c)


## Drama-style title card over the briefing: case number, title, date. Tap to skip.
func _title_card(c: CaseData) -> void:
	var card := ColorRect.new()
	card.name = "TitleCard"
	card.color = Color.BLACK
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(card)
	var box := UiKit.vbox(22)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(box)
	var num := UiKit.label(str(c.raw.get("subtitle", "")), 26, UiKit.ACCENT, false)
	if UiKit.mono_font():
		num.add_theme_font_override("font", UiKit.mono_font())
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(num)
	var rule := ColorRect.new()
	rule.color = Color(UiKit.TEXT, 0.5)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.custom_minimum_size.x = 120
	box.add_child(rule)
	var t := UiKit.story_label(c.title, 60)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var d := UiKit.story_label(_date_ja(str(c.raw.get("date", ""))), 26, UiKit.TEXT_DIM)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(d)

	box.modulate.a = 0.0
	Sfx.play("thump")
	Haptics.play("title_card")
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.8)
	tw.tween_interval(1.6)
	tw.tween_property(card, "modulate:a", 0.0, 0.7)
	tw.tween_callback(card.queue_free)
	card.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and is_instance_valid(card):
			tw.kill()
			card.queue_free())


## "2026/12/06" -> "2026年12月6日" (format from fmt.briefing_date)
static func _date_ja(date: String) -> String:
	var p := date.split("/")
	if p.size() != 3:
		return date
	return L10n.t("fmt.briefing_date", "%s年%d月%d日") % [p[0], int(p[1]), int(p[2])]
