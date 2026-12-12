class_name Transitions
extends RefCounted
## Screen-to-screen effects on top of main.gd's "channel change" veil.
## Two families only: monitor effects while investigating, paper-file effects
## when a case opens. Overlays free themselves when their effect ends.

## Which effect goes with a screen change ("" = the plain channel change).
static func kind(from: String, to: String) -> String:
	if to == "briefing":
		return "file"  # the case file opens
	match [from, to]:
		["title", "cases"]:
			return "power"
		["briefing", "investigation"]:
			return "rec"
		["report", "verdict"]:
			return "submit"
		["verdict", "reconstruction"]:
			return "rewind"
		["verdict", "interlude"], ["verdict", "ending"]:
			return "fade"
	return ""


## Plays the effect for from -> to over `root`. Returns the overlay (null for none).
static func play(root: Control, from: String, to: String, recording_date: String = "") -> Control:
	for child in root.get_children():
		if child is Control and child.is_in_group("screen_transition"):
			child.hide()
			child.queue_free()
	var k := kind(from, to)
	if k == "":
		return null
	var layer := Control.new()
	layer.name = "Transition_" + k
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.z_index = 101
	root.add_child(layer)
	layer.add_to_group("screen_transition")
	var tw := layer.create_tween()
	match k:
		"power":
			_power(layer, tw)
		"file":
			_file(layer, tw)
		"rec":
			_rec(layer, tw, recording_date)
		"submit":
			_submit(layer, tw)
		"rewind":
			_rewind(layer, tw)
		"fade":
			var black := _rect(layer, Color.BLACK)
			tw.tween_property(black, "modulate:a", 0.0, 0.9).set_delay(0.2)
	tw.tween_callback(layer.queue_free)
	return layer


static func _rect(parent: Control, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(r)
	return r


## Monitor switching on: a bright line opens to the full picture.
static func _power(layer: Control, tw: Tween) -> void:
	var black := _rect(layer, Color.BLACK)
	var line := ColorRect.new()
	line.color = Color(UiKit.ACCENT, 0.9)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	line.anchor_right = 1.0
	line.offset_top = -2
	line.offset_bottom = 2
	layer.add_child(line)
	tw.tween_property(line, "offset_top", -900.0, 0.32).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(line, "offset_bottom", 900.0, 0.32).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(line, "modulate:a", 0.0, 0.32)
	tw.parallel().tween_property(black, "modulate:a", 0.0, 0.32).set_delay(0.08)
	Haptics.play("switch")


## Case file opening: the cover lifts away upwards.
static func _file(layer: Control, tw: Tween) -> void:
	var cover := _rect(layer, ConsoleStyle.DEEP)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(center)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel",
		ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 4, 16))
	center.add_child(plate)
	var tab := UiKit.label("CONFIDENTIAL", 26, Color("#c39086"), false)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiKit.mono_font():
		tab.add_theme_font_override("font", UiKit.mono_font())
	plate.add_child(tab)
	var h := layer.get_viewport_rect().size.y
	tw.tween_interval(0.12)
	tw.tween_property(cover, "position:y", -h, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	Sfx.play("click")


## Footage starts: REC lamp and the recording's date before the picture.
static func _rec(layer: Control, tw: Tween, date: String) -> void:
	var black := _rect(layer, Color.BLACK)
	var rec := UiKit.label("● REC", 30, ConsoleStyle.RED, false)
	if UiKit.mono_font():
		rec.add_theme_font_override("font", UiKit.mono_font())
	rec.position = Vector2(48, 48 + UiKit.safe_insets().x)
	black.add_child(rec)
	var d := UiKit.label(date, 40, UiKit.TEXT, false)
	d.name = "RecordingDate"
	if UiKit.mono_font():
		d.add_theme_font_override("font", UiKit.mono_font())
	d.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	d.grow_horizontal = Control.GROW_DIRECTION_BOTH
	black.add_child(d)
	tw.tween_property(rec, "modulate:a", 0.2, 0.18)
	tw.tween_property(rec, "modulate:a", 1.0, 0.18)
	tw.tween_interval(0.25)
	tw.tween_property(black, "modulate:a", 0.0, 0.3)
	Haptics.play("tick")


## Report handed in: a beat of waiting before the verdict.
static func _submit(layer: Control, tw: Tween) -> void:
	# Keep the hidden result controls inactive during the judging beat.
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var black := _rect(layer, Color.BLACK)
	var dots := UiKit.label("・・・", 44, UiKit.TEXT_DIM, false)
	dots.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dots.grow_horizontal = Control.GROW_DIRECTION_BOTH
	black.add_child(dots)
	dots.visible_characters = 0
	for i in 3:
		tw.tween_property(dots, "visible_characters", i + 1, 0.0).set_delay(0.18)
	tw.tween_interval(0.15)
	tw.tween_property(black, "modulate:a", 0.0, 0.25)


## Back to the tape: tracking lines roll down, then the picture settles.
static func _rewind(layer: Control, tw: Tween) -> void:
	var black := _rect(layer, Color(0, 0, 0, 0.75))
	var h := layer.get_viewport_rect().size.y
	var mark := UiKit.label("◀◀", 34, UiKit.TEXT, false)
	mark.position = Vector2(48, 48 + UiKit.safe_insets().x)
	black.add_child(mark)
	for i in 4:
		var bar := ColorRect.new()
		bar.color = Color(1, 1, 1, 0.18)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.offset_top = h * 0.25 * i
		bar.offset_bottom = bar.offset_top + 6 + 4 * (i % 2)
		black.add_child(bar)
		tw.parallel().tween_property(bar, "position:y", bar.offset_top + h, 0.5)
	tw.tween_property(black, "modulate:a", 0.0, 0.2)
	Haptics.play("static")
