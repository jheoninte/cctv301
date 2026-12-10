extends ScreenBase
## Main investigation view (portrait):
##   header (title, evidence count, report button)
##   16:9 CCTV panel + playback bar + "mark anomaly"
##   camera tabs, time slot grid
##   evidence board

var player: ClipPlayer
var current_camera := ""
var current_slot := 0

var _count_label: Label
var _play_btn: Button
var _seek: HSlider
var _time_label: Label
var _toast: Label
var _toast_left := 0.0
var _camera_buttons := {}  # camera id -> Button
var _slot_buttons: Array[Button] = []
var _board: VBoxContainer
var _board_scroll: ScrollContainer
var _board_more: Label
var _all_found: Label
var _count_box: PanelContainer
var _seeking := false
var _markers: Control
var _slow_btn: Button
var _detail: Control
var _tutorial: Control
## Guided first-play tutorial: "" (off), "watch", "mark", "camera", "slot", "report"
var guide_step := ""
var coach: Coach
var _mark_btn: Button
var _hint_btn: Button
var _hint: Control
var _camera_text := {}  # camera id -> base button text (★ is added on top)
var _report_btn: Button
var _cams_row: Control
var _slots_grid: Control
var _last_scrub_ms := 0
const SCRUB_INTERVAL_MS := 90  # seek at most ~11 times/s while dragging


func _ready() -> void:
	Bgm.play("investigation")
	var c := GameState.case_data
	var root := UiKit.vbox(14)
	add_child(UiKit.screen_margin(root, 20))

	# Header: case number + title, evidence count, report
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	# ≡ menu: leave the case (progress is saved) for the case list, options or title.
	var menu_btn := _transport_button("menu")
	menu_btn.name = "MenuButton"
	menu_btn.custom_minimum_size = Vector2(64, 64)
	menu_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(open_menu)
	header.add_child(menu_btn)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var num := UiKit.label(_case_number(), 18, ConsoleStyle.TEXT_DIM, false)
	if UiKit.story_font():
		num.add_theme_font_override("font", UiKit.story_font())
	titles.add_child(num)
	var title := UiKit.story_label(c.title, 32, ConsoleStyle.TEXT, false)
	UiKit.fit_width(title, 20)
	titles.add_child(title)
	header.add_child(titles)
	var count_box := PanelContainer.new()
	count_box.add_theme_stylebox_override("panel", ConsoleStyle.angled(ConsoleStyle.PANEL_HI, ConsoleStyle.EDGE))
	var count_row := HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 8)
	var folder := TextureRect.new()
	folder.texture = ConsoleStyle.icon("folder")
	folder.custom_minimum_size = Vector2(28, 28)
	folder.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	folder.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	folder.modulate = ConsoleStyle.TEXT
	count_row.add_child(folder)
	_count_label = UiKit.label("", 24, ConsoleStyle.CYAN, false)
	count_row.add_child(_count_label)
	count_box.add_child(count_row)
	count_box.name = "EvidenceCount"
	_count_box = count_box
	header.add_child(count_box)
	var report_btn := UiKit.button(UiText.t("to_report"), 64)
	report_btn.name = "ReportButton"
	report_btn.custom_minimum_size.x = 160
	ConsoleStyle.style_button(report_btn, ConsoleStyle.angled(Color(0.45, 0.07, 0.09, 0.95), ConsoleStyle.RED, 0.45))
	ConsoleStyle.set_icon(report_btn, "report", 28)
	report_btn.add_theme_font_size_override("font_size", 26)
	report_btn.pressed.connect(func(): navigate.emit("report"))
	_report_btn = report_btn
	header.add_child(report_btn)
	root.add_child(header)

	# CCTV monitor: framed 16:9 picture with corner brackets
	var monitor := PanelContainer.new()
	monitor.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.35, Color.BLACK, 4, 6))
	player = ClipPlayer.new()
	player.finished.connect(_refresh_play_button)
	monitor.add_child(player)
	player.add_child(BracketFrame.new())
	root.add_child(monitor)
	root.resized.connect(func(): player.custom_minimum_size.y = (root.size.x - 12.0) * 9.0 / 16.0)

	# Transport bar: -5s, play/pause, +5s, seek, time
	var bar_panel := PanelContainer.new()
	bar_panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 8))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar_panel.add_child(bar)
	var back := _transport_button("rewind")
	back.pressed.connect(func(): _jump(-5.0))
	bar.add_child(back)
	_play_btn = _transport_button("pause")
	_play_btn.custom_minimum_size.x = 76
	_play_btn.pressed.connect(_toggle_play)
	bar.add_child(_play_btn)
	var fwd := _transport_button("forward")
	fwd.pressed.connect(func(): _jump(5.0))
	bar.add_child(fwd)
	# 0.5x: slow motion for short moments (stays on while the case is open).
	_slow_btn = _transport_button("forward")
	_slow_btn.name = "SlowButton"
	_slow_btn.icon = null
	_slow_btn.text = "0.5×"
	_slow_btn.toggle_mode = true
	if UiKit.mono_font():
		_slow_btn.add_theme_font_override("font", UiKit.mono_font())
	_slow_btn.add_theme_font_size_override("font_size", 20)
	_slow_btn.toggled.connect(func(on: bool):
		set_slow(on)
		if on:
			_show_toast(UiText.t("slow_on"), UiKit.HINT))
	bar.add_child(_slow_btn)
	_seek = HSlider.new()
	_seek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seek.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_seek.step = 0.01
	_style_seek(_seek)
	_seek.drag_started.connect(func(): _seeking = true)
	_seek.drag_ended.connect(_on_seek_end)
	_seek.value_changed.connect(_on_seek_scrub)
	bar.add_child(_seek)
	# ◆ where clues in this clip were found (T07)
	_markers = Control.new()
	_markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_markers.draw.connect(_draw_markers)
	_markers.resized.connect(_markers.queue_redraw)
	_seek.add_child(_markers)
	_time_label = UiKit.label("", 20, ConsoleStyle.TEXT, false)
	if UiKit.mono_font():
		_time_label.add_theme_font_override("font", UiKit.mono_font())
	bar.add_child(_time_label)
	root.add_child(bar_panel)

	# Primary actions: mark (red, angled) and hint (dark, gold)
	var mark_btn := UiKit.button(UiText.t("mark"), 92)
	mark_btn.name = "MarkButton"
	ConsoleStyle.style_button(mark_btn, ConsoleStyle.angled(Color(0.5, 0.06, 0.09, 0.96), ConsoleStyle.RED, 0.55),
		ConsoleStyle.angled(Color(0.7, 0.1, 0.12, 1.0), Color("ff6a6f"), 0.8))
	ConsoleStyle.set_icon(mark_btn, "mark", 38, Color("ffd0d2"))
	mark_btn.add_theme_font_size_override("font_size", 30)
	mark_btn.add_theme_color_override("font_color", ConsoleStyle.TEXT)
	mark_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	if UiKit.story_font():
		mark_btn.add_theme_font_override("font", UiKit.story_font())
	mark_btn.pressed.connect(_on_mark)
	_mark_btn = mark_btn
	mark_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mark_btn.size_flags_stretch_ratio = 1.6
	var mark_row := HBoxContainer.new()
	mark_row.add_theme_constant_override("separation", 16)
	mark_row.add_child(mark_btn)
	var hint_btn := UiKit.button(UiText.t("hint"), 92)
	hint_btn.name = "HintButton"
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ConsoleStyle.style_button(hint_btn, ConsoleStyle.angled(ConsoleStyle.PANEL_HI, ConsoleStyle.EDGE, 0.0))
	ConsoleStyle.set_icon(hint_btn, "star" if Store.no_ads() else "video_ad", 36, ConsoleStyle.GOLD)
	hint_btn.add_theme_font_size_override("font_size", 28)
	hint_btn.add_theme_color_override("font_color", ConsoleStyle.GOLD)
	hint_btn.add_theme_color_override("font_pressed_color", ConsoleStyle.GOLD)
	hint_btn.add_theme_color_override("font_hover_color", ConsoleStyle.GOLD)
	if UiKit.story_font():
		hint_btn.add_theme_font_override("font", UiKit.story_font())
	hint_btn.pressed.connect(open_hint)
	_hint_btn = hint_btn
	mark_row.add_child(hint_btn)
	root.add_child(mark_row)

	_toast = UiKit.label("", 24, UiKit.HINT, false)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.custom_minimum_size.y = 30
	root.add_child(_toast)

	# Camera cards: keyframe thumbnail + label
	var cams := HBoxContainer.new()
	cams.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for cam in c.cameras:
		var cam_text := "%s\n%s" % [cam.get("label", ""), cam.get("name", "")]
		var cam_id := str(cam.get("id", ""))
		var b := UiKit.button(cam_text, 170)
		b.add_theme_font_size_override("font_size", UiKit.text_px(19))
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		var kf := c.keyframe_path(cam_id)
		if kf != "":
			b.icon = load(kf)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation", 6)
		ConsoleStyle.style_button(b, ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 8),
			ConsoleStyle.panel(ConsoleStyle.CYAN, 0.45, Color(0.06, 0.2, 0.22, 0.96), 6, 8))
		b.add_theme_color_override("font_color", ConsoleStyle.TEXT_DIM)
		b.add_theme_color_override("font_pressed_color", ConsoleStyle.TEXT)
		b.add_theme_color_override("font_hover_pressed_color", ConsoleStyle.TEXT)
		b.add_theme_color_override("icon_normal_color", Color(0.7, 0.78, 0.8))
		b.add_theme_color_override("icon_pressed_color", Color.WHITE)
		b.add_theme_color_override("icon_hover_pressed_color", Color.WHITE)
		b.pressed.connect(func(): select(cam_id, current_slot))
		cams.add_child(b)
		_camera_buttons[cam_id] = b
		_camera_text[cam_id] = cam_text
	root.add_child(cams)
	_cams_row = cams

	# Time slots
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in c.slots.size():
		var b := UiKit.button(c.slot_time(i), 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UiKit.text_px(26))
		if UiKit.mono_font():
			b.add_theme_font_override("font", UiKit.mono_font())
		var slot := i
		b.pressed.connect(func(): select(current_camera, slot))
		grid.add_child(b)
		_slot_buttons.append(b)
	root.add_child(grid)
	_slots_grid = grid

	# Evidence board. The heading row carries a "↓ N more" badge while cards
	# are below the fold (outside the list, so it never covers a card).
	var board_head := HBoxContainer.new()
	var heading := ConsoleStyle.heading(UiText.t("board"), 28)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_head.add_child(heading)
	_all_found = UiKit.label(UiText.t("all_found"), 20, ConsoleStyle.GOLD, false)
	_all_found.name = "AllFound"
	_all_found.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_all_found.add_theme_stylebox_override("normal", ConsoleStyle.panel(ConsoleStyle.GOLD, 0.3, Color(0.12, 0.09, 0.02, 0.92), 14, 6))
	_all_found.visible = false
	board_head.add_child(_all_found)
	_board_more = UiKit.label("", 20, ConsoleStyle.CYAN, false)
	_board_more.name = "BoardMore"
	_board_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_board_more.add_theme_stylebox_override("normal", ConsoleStyle.panel(ConsoleStyle.CYAN, 0.25, Color(0.03, 0.07, 0.09, 0.92), 14, 6))
	_board_more.visible = false
	board_head.add_child(_board_more)
	root.add_child(board_head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_board = UiKit.vbox(10)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_board)
	_board_scroll = scroll
	root.add_child(scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v): _update_board_more())
	scroll.get_v_scroll_bar().changed.connect(_update_board_more)

	GameState.clue_found.connect(func(_id):
		_refresh_board()
		_markers.queue_redraw())
	_refresh_board()
	# Back from options / the report: the same camera, time slot and moment.
	if GameState.view.get("case", "") == GameState.case_id and _camera_buttons.has(str(GameState.view.get("camera", ""))):
		select(str(GameState.view["camera"]), int(GameState.view.get("slot", 0)))
		player.seek(float(GameState.view.get("time", 0.0)))
	else:
		select(str(c.cameras[0].get("id", "")), 0)
	set_slow(bool(GameState.view.get("slow", false)))
	if not Settings.tutorial_done and not "--smoke" in OS.get_cmdline_user_args():
		start_guide.call_deferred()


## Remember where in the clip we were, for when this screen comes back.
func _exit_tree() -> void:
	if GameState.view.get("case", "") == GameState.case_id and player:
		GameState.view["time"] = player.get_time()


func _case_number() -> String:
	for e in Store.cases:
		if str(e.get("id", "")) == GameState.case_id:
			return str(e.get("number", ""))  # "CASE 01", same as other screens
	return ""


## Slow motion on / off (also used by the smoke test).
func set_slow(on: bool) -> void:
	GameState.view["slow"] = on
	player.set_speed(0.5 if on else 1.0)
	_slow_btn.set_pressed_no_signal(on)
	_slow_btn.add_theme_color_override("font_color", UiKit.HINT if on else ConsoleStyle.TEXT)
	_slow_btn.add_theme_color_override("font_pressed_color", UiKit.HINT)
	_slow_btn.add_theme_color_override("font_hover_color", UiKit.HINT if on else ConsoleStyle.TEXT)


func _transport_button(icon_name: String) -> Button:
	var b := UiKit.button("", 60)
	b.custom_minimum_size.x = 64
	ConsoleStyle.style_button(b, ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL_HI, 6, 8),
		ConsoleStyle.panel(ConsoleStyle.CYAN, 0.4, Color(0.07, 0.24, 0.27, 0.95), 6, 8))
	ConsoleStyle.set_icon(b, icon_name, 26)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _style_seek(s: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.35, 0.4, 0.42)
	track.set_corner_radius_all(3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = ConsoleStyle.RED
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := _knob_texture()
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", knob)


static var _knob: Texture2D

static func _knob_texture() -> Texture2D:
	if _knob == null:
		var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
		for y in 28:
			for x in 28:
				var d := Vector2(x - 13.5, y - 13.5).length()
				var a := clampf(12.5 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.93, 0.95, 0.95, a))
		_knob = ImageTexture.create_from_image(img)
	return _knob


func _jump(delta: float) -> void:
	player.seek(clampf(player.get_time() + delta, 0.0, player.get_length()))
	Haptics.play("tick")


func select(camera_id: String, slot: int) -> void:
	if guide_step in ["camera", "slot"] and (camera_id != current_camera or slot != current_slot):
		_guide_after_select.call_deferred()
	var c := GameState.case_data
	current_camera = camera_id
	current_slot = slot
	var clip := c.clip_at(camera_id, slot)
	var video := c.video_path(clip)
	# Placeholder clips have nothing to see, so they always show the description.
	var caption := GameState.debug_captions or video == "" or video.contains("/_placeholder/")
	player.set_clip(clip, c.camera(camera_id), c.slot_time(slot), str(c.raw.get("date", "")),
		video, c.keyframe_path(camera_id), caption)
	GameState.mark_viewed(clip)
	player.play()
	_seek.max_value = player.get_length()
	_camera_buttons[camera_id].button_pressed = true
	_refresh_slots()
	GameState.view = {"case": GameState.case_id, "camera": camera_id, "slot": slot, "time": 0.0,
		"slow": bool(GameState.view.get("slow", false)) and GameState.view.get("case", "") == GameState.case_id}
	_markers.queue_redraw()
	_refresh_play_button()


func current_clip() -> Dictionary:
	return GameState.case_data.clip_at(current_camera, current_slot)


func _process(delta: float) -> void:
	GameState.add_play_time(delta)
	if not _seeking:
		_seek.set_value_no_signal(player.get_time())
	_time_label.text = "%04.1f / %04.1f" % [player.get_time(), player.get_length()]
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.text = ""
	if guide_step == "watch":
		_guide_watch()


# --- Guided tutorial -------------------------------------------------------
# Learn by doing on the first clip: watch, the clip pauses on the clue,
# tap "mark" (first evidence photo), then switch camera, time, and meet the
# report button. Each step is one short line.

func start_guide() -> void:
	var clip := current_clip()
	if clip.get("anomalies", []).is_empty():
		Settings.set_tutorial_done()
		return
	guide_step = "watch"
	coach = Coach.new()
	add_child(coach)
	coach.focus(player.get_global_rect(), UiText.t("coach_watch"), false)
	player.seek(0.0)
	player.play()
	_refresh_play_button()


## Pause on the first clue and spotlight the mark button.
func _guide_watch() -> void:
	var a: Dictionary = current_clip().get("anomalies", [])[0]
	var start := float(a.get("start", 0.0))
	var end := float(a.get("end", 0.0))
	var t := player.get_time()
	if t >= minf(start + 1.0, (start + end) / 2.0):
		player.pause()
		_refresh_play_button()
		guide_step = "mark"
		Sfx.play("thump")
		Haptics.play("heartbeat")
		coach.focus(_mark_btn.get_global_rect(), UiText.t("coach_mark"))
	elif not player.is_playing() and t >= player.get_length() - 0.05:
		player.seek(0.0)
		player.play()


func _guide_after_mark(found_new: bool) -> void:
	if guide_step != "mark" or not found_new:
		return
	guide_step = "camera"
	await get_tree().create_timer(1.6).timeout
	if guide_step == "camera" and is_instance_valid(coach):
		coach.focus(_cams_row.get_global_rect(), UiText.t("coach_camera"))


func _guide_after_select() -> void:
	match guide_step:
		"camera":
			guide_step = "slot"
			coach.focus(_slots_grid.get_global_rect(), UiText.t("coach_slot"))
		"slot":
			guide_step = "report"
			Settings.set_tutorial_done()
			coach.focus(_report_btn.get_global_rect(), UiText.t("coach_report"), true, true)
			coach.continued.connect(end_guide, CONNECT_ONE_SHOT)


func end_guide() -> void:
	guide_step = ""
	Settings.set_tutorial_done()
	if is_instance_valid(coach):
		coach.finish()
	coach = null


func _toggle_play() -> void:
	if player.is_playing():
		player.pause()
	else:
		player.play()
	_refresh_play_button()


func _refresh_play_button() -> void:
	_play_btn.icon = ConsoleStyle.icon("pause" if player.is_playing() else "play")


## While dragging, follow the thumb with throttled seeks so the picture moves.
## A tap on the bar (no drag) also lands here and seeks once.
func _on_seek_scrub(value: float) -> void:
	var now := Time.get_ticks_msec()
	if _seeking and now - _last_scrub_ms < SCRUB_INTERVAL_MS:
		return
	_last_scrub_ms = now
	if _seeking and int(value) != int(player.get_time()):
		Haptics.play("tick")
	player.seek(value)


func _on_seek_end(_changed: bool) -> void:
	_seeking = false
	player.seek(_seek.value)


func _on_mark() -> void:
	var snap := player.snapshot()
	var r := GameState.mark(current_clip(), player.get_time())
	match r["status"]:
		"new":
			Sfx.play("shutter")
			Sfx.play("mark_found")
			Haptics.play("shutter")
			if snap:
				GameState.set_clue_photo(r["clue"], snap)
			_refresh_board()
			_photo_fly(GameState.clue_photo(r["clue"]), str(GameState.case_data.clue(r["clue"]).get("title", "")))
			if guide_step == "mark":
				coach.visible = false
				_guide_after_mark(true)
			player.flash(UiKit.ACCENT, true)
			_show_toast(UiText.t("mark_new") % GameState.case_data.clue(r["clue"]).get("title", ""), UiKit.ACCENT)
			_refresh_slots()
		"already":
			Sfx.play("mark_already")
			Haptics.play("already")
			player.flash(UiKit.TEXT_DIM, false)
			_show_toast(UiText.t("mark_already"), UiKit.TEXT_DIM)
		_:
			Haptics.play("miss")
			Sfx.play("mark_none")
			player.flash(UiKit.ALERT, false)
			_show_toast(UiText.t("mark_none"), UiKit.HINT)


## Shutter: the frame turns into a photo, tilts, and drops onto the evidence board.
func _photo_fly(photo: Texture2D, caption: String) -> void:
	if photo == null:
		return
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(Color("efeae0"), 4, 10))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.vbox(6)
	frame.add_child(v)
	var pic := TextureRect.new()
	pic.texture = photo
	pic.custom_minimum_size = Vector2(320, 180)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	v.add_child(pic)
	var cap := UiKit.story_label(caption, 22, Color("2a2a2a"), false)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	add_child(frame)
	var pr := player.get_global_rect()
	frame.reset_size()
	frame.pivot_offset = frame.size / 2.0
	frame.position = pr.get_center() - frame.size / 2.0
	frame.scale = Vector2(pr.size.x / frame.size.x, pr.size.x / frame.size.x)
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0.85)
	white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(white)
	var target := _board.get_global_rect()
	var dest := Vector2(target.position.x + 40, target.position.y) - frame.size / 2.0 + Vector2(frame.size.x * 0.25, 0)
	var tw := create_tween()
	tw.tween_property(white, "color:a", 0.0, 0.25)
	tw.parallel().tween_property(frame, "scale", Vector2(0.95, 0.95), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(frame, "rotation", deg_to_rad(randf_range(-6.0, 6.0)), 0.35)
	tw.tween_interval(0.7)
	tw.tween_property(frame, "position", dest, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(frame, "scale", Vector2(0.3, 0.3), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(frame, "modulate:a", 0.0, 0.45).set_delay(0.2)
	tw.tween_callback(frame.queue_free)


func _show_toast(text: String, color: Color = UiKit.HINT) -> void:
	_toast.text = L10n.keep_tail(text)
	_toast.add_theme_color_override("font_color", color)
	_toast_left = 2.5


func _refresh_slots() -> void:
	var c := GameState.case_data
	# ★ on a camera tab: one of its time slots has a hint.
	for cam_id in _camera_buttons:
		var starred := false
		for i in c.slots.size():
			if GameState.hint_clips.has(str(c.clip_at(cam_id, i).get("id", ""))):
				starred = true
		var label_text: String = _camera_text[cam_id]
		_camera_buttons[cam_id].text = ("★ " + label_text) if starred else label_text
	for i in _slot_buttons.size():
		var clip := c.clip_at(current_camera, i)
		var marks := ""
		if GameState.hint_clips.has(str(clip.get("id", ""))):
			marks += "★"
		if GameState.clip_has_found_clue(clip):
			marks += "◆"
		var b := _slot_buttons[i]
		b.text = c.slot_time(i) + ((" " + marks) if marks != "" else "")
		var seen := GameState.viewed_clips.has(str(clip.get("id", "")))
		var cur := i == current_slot
		b.add_theme_color_override("font_color", ConsoleStyle.TEXT if seen or cur else ConsoleStyle.TEXT_DIM)
		b.add_theme_color_override("font_hover_color", ConsoleStyle.TEXT)
		if cur:
			ConsoleStyle.style_button(b, ConsoleStyle.panel(ConsoleStyle.CYAN, 0.45, Color(0.06, 0.2, 0.22, 0.96), 6, 8))
		else:
			ConsoleStyle.style_button(b, ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 8),
				ConsoleStyle.panel(ConsoleStyle.CYAN, 0.3, ConsoleStyle.PANEL_HI, 6, 8))


func _refresh_board() -> void:
	var c := GameState.case_data
	# Only how many things were logged: which of them are real clues (and how many
	# there are) is the player's to work out, and is shown after solving.
	_count_label.text = str(GameState.found_clues.size())
	_all_found.visible = false
	for child in _board.get_children():
		_board.remove_child(child)  # now, so counts below never see old cards
		child.queue_free()
	if GameState.found_clues.is_empty():
		_board.add_child(UiKit.label(UiText.t("board_empty"), 22, UiKit.TEXT_DIM))
		return
	var newest_first := GameState.found_clues.duplicate()
	newest_first.reverse()  # a new find shows at the top, where the photo flies to
	for clue_id in newest_first:
		var clue := c.clue(clue_id)
		var cid := str(clue_id)
		var card := Button.new()
		card.custom_minimum_size.y = 120
		ConsoleStyle.style_button(card, ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 6, 10),
			ConsoleStyle.panel(ConsoleStyle.CYAN, 0.35, ConsoleStyle.PANEL_HI, 6, 10))
		card.pressed.connect(func():
			UiKit.click(card)
			show_clue_detail(cid))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_top = 10
		row.offset_right = -10
		row.offset_bottom = -10
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var thumb := PanelContainer.new()
		thumb.add_theme_stylebox_override("panel", ConsoleStyle.panel(Color("55666b"), 0.0, Color.BLACK, 2, 2))
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TextureRect.new()
		pic.texture = GameState.clue_photo(cid)
		pic.custom_minimum_size = Vector2(176, 99)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb.add_child(pic)
		var play := TextureRect.new()
		play.texture = ConsoleStyle.icon("play")
		play.custom_minimum_size = Vector2(22, 22)
		play.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		play.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		play.offset_left = -30
		play.offset_top = -30
		play.offset_right = -8
		play.offset_bottom = -8
		play.modulate = Color(1, 1, 1, 0.85)
		play.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(play)
		row.add_child(thumb)
		var text := UiKit.vbox(4)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := UiKit.story_label(str(clue.get("title", "")), 24, ConsoleStyle.TEXT, false)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(t)
		var body := UiKit.story_label(str(clue.get("text", "")), 19, ConsoleStyle.TEXT_DIM)
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_child(body)
		row.add_child(text)
		card.add_child(row)
		row.minimum_size_changed.connect(func(): card.custom_minimum_size.y = row.get_combined_minimum_size().y + 20)
		_board.add_child(card)
	_board_scroll.scroll_vertical = 0
	_update_board_more.call_deferred()


## Every clue in the case (red herrings too) is on the board.
func all_found() -> bool:
	var c := GameState.case_data
	return c != null and not c.clues.is_empty() and GameState.found_clues.size() >= c.clues.size()



## "↓ N more" badge: cards whose top is below the visible part of the board.
func _update_board_more() -> void:
	if _board_more == null or _board_scroll == null:
		return
	var bottom := _board_scroll.scroll_vertical + _board_scroll.size.y
	var hidden := 0
	for card in _board.get_children():
		if card is Button and not card.is_queued_for_deletion() and card.position.y + 24.0 > bottom:
			hidden += 1
	_board_more.visible = hidden > 0
	if hidden > 0:
		_board_more.text = UiText.t("board_more") % hidden


func _draw_markers() -> void:
	var clip := current_clip()
	var length := player.get_length()
	if clip.is_empty() or length <= 0.0:
		return
	# HSlider's grabber travels inside a small inset on both ends.
	var inset := 10.0
	var w := _markers.size.x - inset * 2.0
	var y := _markers.size.y * 0.5 - 16.0
	# ★ clip after several reports: a gold band over the part worth watching.
	var seg: Array = GameState.hint_segments.get(str(clip.get("id", "")), [])
	if seg.size() == 2:
		var x0 := inset + w * clampf(float(seg[0]), 0.0, length) / length
		var x1 := inset + w * clampf(float(seg[1]), 0.0, length) / length
		_markers.draw_rect(Rect2(x0, _markers.size.y * 0.5 - 5.0, maxf(x1 - x0, 4.0), 10.0), Color(UiKit.HINT, 0.55))
	for a in clip.get("anomalies", []):
		var clue_id := str(a.get("clue", ""))
		if not GameState.found_at.has(clue_id):
			continue
		var t := clampf(float(GameState.found_at[clue_id]), 0.0, length)
		var x := inset + w * t / length
		var pts := PackedVector2Array([Vector2(x, y - 7), Vector2(x + 7, y), Vector2(x, y + 7), Vector2(x - 7, y)])
		_markers.draw_colored_polygon(pts, ConsoleStyle.CYAN)


## Evidence card detail (T06): clue text + where it was seen, with a jump to it.
func show_clue_detail(clue_id: String) -> void:
	_close_detail()
	var c := GameState.case_data
	var clue := c.clue(clue_id)
	var clip := c.clip_by_id(str(clue.get("clip", "")))
	var cam := c.camera(str(clip.get("camera", "")))
	var box := UiKit.vbox(18)
	box.add_child(UiKit.story_label("◆ " + str(clue.get("title", "")), 32, UiKit.ACCENT))
	box.add_child(UiKit.label("%s %s  %s" % [cam.get("label", ""), cam.get("name", ""),
		c.slot_time(int(clip.get("slot", 0)))], 22, UiKit.TEXT_DIM))
	box.add_child(UiKit.story_label(str(clue.get("text", "")), 26))
	var go := UiKit.button(UiText.t("to_clip"), 80)
	go.name = "ToClipButton"
	go.pressed.connect(func():
		_close_detail()
		select(str(clip.get("camera", "")), int(clip.get("slot", 0)))
		player.seek(float(GameState.found_at.get(clue_id, 0.0))))
	box.add_child(go)
	var close := UiKit.button(UiText.t("close"), 64)
	close.pressed.connect(_close_detail)
	box.add_child(close)
	_detail = _modal(box)


func _close_detail() -> void:
	if is_instance_valid(_detail):
		_detail.queue_free()
	_detail = null


# --- Hint (rewarded ad) ----------------------------------------------------
# The hint points at one clue the solution needs that the player has not found:
# its camera tab and time slot get a ★, like the hints after a wrong report.
# It costs one rewarded ad watched to the end (free with 広告なし＋ヒント無制限). With no ad loaded the
# dialog says so and a new ad starts loading for the next try.

func open_hint() -> void:
	_close_hint()
	var box := UiKit.vbox(18)
	box.add_child(UiKit.story_label("★ " + UiText.t("hint_title"), 32, UiKit.HINT))
	var clue_id := GameState.next_hint_clue()
	if clue_id == "":
		box.add_child(UiKit.story_label(UiText.t("hint_none"), 26))
	elif Store.no_ads():
		# 広告なし＋ヒント無制限: the hint is free.
		box.add_child(UiKit.story_label(UiText.t("hint_offer_free"), 26))
		var free_btn := UiKit.button(UiText.t("hint_show"), 88)
		free_btn.name = "HintGoButton"
		free_btn.add_theme_color_override("font_color", UiKit.HINT)
		free_btn.pressed.connect(func():
			Analytics.log_event("hint_free", {"case_id": GameState.case_id, "clue_id": clue_id})
			give_hint(clue_id))
		box.add_child(free_btn)
	elif not Ads.is_ready():
		Ads.preload_ad()
		box.add_child(UiKit.story_label(UiText.t("hint_no_ad"), 26))
	else:
		box.add_child(UiKit.story_label(UiText.t("hint_offer"), 26))
		var go := UiKit.button(UiText.t("hint_watch_ad"), 88)
		go.name = "HintGoButton"
		go.add_theme_color_override("font_color", UiKit.HINT)
		go.icon = UiKit.ad_icon(30)
		go.add_theme_constant_override("h_separation", 12)
		go.pressed.connect(_on_hint_go)
		box.add_child(go)
	var close := UiKit.button(UiText.t("close"), 64)
	close.pressed.connect(_close_hint)
	box.add_child(close)
	_hint = _modal(box)


func _on_hint_go() -> void:
	_close_hint()
	var clue_id := GameState.next_hint_clue()
	if clue_id == "":
		return
	Analytics.log_event("hint_requested", {"case_id": GameState.case_id})
	player.pause()
	_refresh_play_button()
	Ads.show_rewarded(_on_hint_ad.bind(clue_id))


func _on_hint_ad(result: String, clue_id: String) -> void:
	if not is_inside_tree():
		return
	Analytics.log_event("hint_" + ("rewarded" if result == "rewarded" else
		"ad_skipped" if result == "skipped" else "ad_unavailable"),
		{"case_id": GameState.case_id, "clue_id": clue_id})
	if result == "rewarded":
		give_hint(clue_id)
	elif result == "skipped":
		_show_toast(UiText.t("hint_skipped"), UiKit.TEXT_DIM)
	else:
		_show_toast(UiText.t("hint_no_ad").replace("\n", ""), UiKit.TEXT_DIM)


## Put the ★ on the clue's camera and time slot and say where to look.
func give_hint(clue_id: String) -> void:
	var c := GameState.case_data
	var clip := GameState.use_hint(clue_id)
	if clip.is_empty():
		return
	var cam_id := str(clip.get("camera", ""))
	var slot := int(clip.get("slot", 0))
	var cam := c.camera(cam_id)
	Sfx.play("card")
	Haptics.play("switch")
	_refresh_slots()
	_close_hint()
	var box := UiKit.vbox(18)
	box.add_child(UiKit.story_label("★ " + UiText.t("hint_title"), 32, UiKit.HINT))
	var qid := Hint.focus_question(c, clue_id, GameState.hint_focus())
	if qid != "":
		# After a report: this footage answers the question that went wrong.
		box.add_child(UiKit.story_label(UiText.t("hint_point_question") % [Verdict.question_prompt(c, qid),
			cam.get("label", ""), cam.get("name", ""), c.slot_time(slot)], 26))
	else:
		box.add_child(UiKit.story_label(UiText.t("hint_point") % [cam.get("label", ""), cam.get("name", ""),
			c.slot_time(slot)], 26))
	var go := UiKit.button(UiText.t("to_clip"), 80)
	go.name = "HintToClipButton"
	go.pressed.connect(func():
		_close_hint()
		select(cam_id, slot))
	box.add_child(go)
	var close := UiKit.button(UiText.t("close"), 64)
	close.pressed.connect(_close_hint)
	box.add_child(close)
	_hint = _modal(box)


func _close_hint() -> void:
	if is_instance_valid(_hint):
		_hint.queue_free()
	_hint = null


## ≡ menu. Everything found so far is already saved, so leaving loses nothing.
var _menu: Control


func open_menu() -> void:
	close_menu()
	player.pause()
	_refresh_play_button()
	var box := UiKit.vbox(16)
	box.add_child(UiKit.story_label(UiText.t("menu_title"), 32, UiKit.ACCENT))
	box.add_child(UiKit.label(UiText.t("menu_saved"), 22, UiKit.TEXT_DIM))
	var items := [
		["MenuResume", "menu_resume", ""],
		["MenuCases", "to_cases", "cases"],
		["MenuOptions", "options", "options"],
		["MenuTitle", "to_title", "title"],
	]
	for it in items:
		var b := UiKit.button(UiText.t(it[1]), 80 if it[2] == "" else 72)
		b.name = it[0]
		if it[2] == "":
			ConsoleStyle.primary(b, "play")
		var target: String = it[2]
		b.pressed.connect(func(): _menu_go(target))
		box.add_child(b)
	_menu = _modal(box)
	_menu.name = "Menu"


func close_menu() -> void:
	if is_instance_valid(_menu):
		_menu.queue_free()
	_menu = null


func _menu_go(target: String) -> void:
	close_menu()
	if target == "":
		player.play()
		_refresh_play_button()
		return
	GameState.save_progress()
	if target == "options":
		load("res://scripts/ui/options_screen.gd").return_to = "investigation"
	navigate.emit(target)


## First-run walkthrough: three short pages over the investigation screen.
func _show_tutorial(page: int = 0) -> void:
	if is_instance_valid(_tutorial):
		_tutorial.queue_free()
	var pages := ["tut_1", "tut_2", "tut_3"]
	var box := UiKit.vbox(18)
	box.add_child(UiKit.label("%d / %d" % [page + 1, pages.size()], 22, UiKit.TEXT_DIM))
	box.add_child(UiKit.story_label(UiText.t(pages[page] + "_title"), 32, UiKit.ACCENT))
	box.add_child(UiKit.story_label(UiText.t(pages[page] + "_text"), 26))
	var last := page == pages.size() - 1
	var b := UiKit.button(UiText.t("tut_start" if last else "next"), 80)
	b.pressed.connect(func():
		if last:
			Settings.set_tutorial_done()
			_tutorial.queue_free()
			player.play()
			_refresh_play_button()
		else:
			_show_tutorial(page + 1))
	box.add_child(b)
	player.pause()
	_refresh_play_button()
	_tutorial = _modal(box)


## Dimmed full-screen layer with a centered panel. Returns the layer.
func _modal(content: Control) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 600
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.35, Color(0.04, 0.1, 0.12, 0.97), 8, 28))
	panel.add_child(content)
	center.add_child(panel)
	add_child(layer)
	return layer
