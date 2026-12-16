extends ScreenBase
## 「事件の再構成」: the solved case replayed as one night, in time order.
## Each step plays its clip from the key moment while the true story is
## written underneath; steps advance on their own (or with ◀ ▶).

const STEP_SECONDS := 6.5

var player: ClipPlayer
var step := -1
var _steps: Array = []
var _caption: Label
var _where: Label
var _dots: HBoxContainer
var _prev: Button
var _next: Button
var _left := 0.0
var _auto := true


func _ready() -> void:
	var c := GameState.case_data
	_steps = Reconstruction.steps(c)
	var v := UiKit.vbox(18)
	add_child(UiKit.screen_margin(v, 32))
	var top := HBoxContainer.new()
	var titles := UiKit.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(UiKit.label(str(c.raw.get("subtitle", "")), 20, ConsoleStyle.TEXT_DIM, false))
	titles.add_child(UiKit.story_label(UiText.t("recon_title"), 40, ConsoleStyle.GOLD, false))
	top.add_child(titles)
	var close := ConsoleStyle.action_icon("close", UiText.t("close"))
	close.name = "CloseButton"
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func(): navigate.emit("verdict"))
	top.add_child(close)
	v.add_child(top)

	var monitor := PanelContainer.new()
	monitor.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.GOLD, 0.3, Color.BLACK, 4, 6))
	player = ClipPlayer.new()
	player.set_muted(true)
	monitor.add_child(player)
	player.add_child(BracketFrame.new())
	v.add_child(monitor)
	v.resized.connect(func(): player.custom_minimum_size.y = (v.size.x - 12.0) * 9.0 / 16.0)

	# Timeline: one dot per step, the current one lit.
	_dots = HBoxContainer.new()
	_dots.name = "Timeline"
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 10)
	v.add_child(_dots)

	_where = UiKit.label("", 22, ConsoleStyle.CYAN, false)
	if UiKit.mono_font():
		_where.add_theme_font_override("font", UiKit.mono_font())
	v.add_child(_where)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 22))
	panel.custom_minimum_size.y = 190
	_caption = UiKit.story_label("", 28, ConsoleStyle.TEXT)
	_caption.name = "Caption"
	_caption.visible_ratio = 0.0
	panel.add_child(_caption)
	v.add_child(panel)
	v.add_child(UiKit.spacer())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_prev = UiKit.button("", 84)
	_prev.name = "PrevButton"
	_prev.custom_minimum_size.x = 120
	ConsoleStyle.set_icon(_prev, "rewind", 30)
	_prev.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prev.pressed.connect(func():
		_auto = false
		go_step(step - 1))
	row.add_child(_prev)
	_next = UiKit.button(UiText.t("next"), 84)
	_next.name = "NextButton"
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ConsoleStyle.primary(_next, "next")
	_next.pressed.connect(func():
		if step >= _steps.size() - 1:
			navigate.emit("verdict")
		else:
			go_step(step + 1))
	row.add_child(_next)
	v.add_child(row)

	for i in _steps.size():
		var d := ColorRect.new()
		d.custom_minimum_size = Vector2(36, 8)
		_dots.add_child(d)
	go_step.call_deferred(0)


func go_step(i: int) -> void:
	if _steps.is_empty():
		return
	step = clampi(i, 0, _steps.size() - 1)
	var c := GameState.case_data
	var s: Dictionary = _steps[step]
	var clip := c.clip_by_id(str(s.get("clip", "")))
	var cam_id := str(clip.get("camera", ""))
	var slot := int(clip.get("slot", 0))
	player.set_clip(clip, c.camera(cam_id), c.slot_time(slot), str(c.raw.get("date", "")),
		c.video_path(clip), c.keyframe_path(cam_id), false)
	# From the key moment: the step's "at", else just before the clip's first clue.
	var at := 0.0
	var anomalies: Array = clip.get("anomalies", [])
	if s.has("at"):
		at = float(s["at"])
	elif not anomalies.is_empty():
		at = maxf(0.0, float(anomalies[0].get("start", 0.0)) - 0.5)
	player.seek(at)
	player.play()
	var cam := c.camera(cam_id)
	_where.text = "%d/%d   %s  %s  %s" % [step + 1, _steps.size(), c.slot_display(slot, cam_id), cam.get("label", ""), cam.get("name", "")]
	_caption.text = L10n.keep_tail(str(s.get("text", "")))
	_caption.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(_caption, "visible_ratio", 1.0, clampf(_caption.text.length() * 0.035, 0.6, 2.2))
	for d in _dots.get_child_count():
		(_dots.get_child(d) as ColorRect).color = ConsoleStyle.GOLD if d == step else (ConsoleStyle.TEXT_DIM if d < step else Color(0.3, 0.34, 0.36))
	_prev.disabled = step == 0
	var last := step >= _steps.size() - 1
	_next.text = UiText.t("recon_done" if last else "next")
	_left = STEP_SECONDS
	Sfx.play("card")
	Haptics.play("tick")


func _process(delta: float) -> void:
	if not _auto or step < 0 or step >= _steps.size() - 1:
		return
	_left -= delta
	if _left <= 0.0:
		go_step(step + 1)
