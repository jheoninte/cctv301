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
var _seeking := false
var _markers: Control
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
	add_child(UiKit.margin(root, 20))

	# Header
	var header := HBoxContainer.new()
	var title := UiKit.story_label(c.title, 28, UiKit.TEXT, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	header.add_child(title)
	_count_label = UiKit.label("", 24, UiKit.ACCENT, false)
	header.add_child(_count_label)
	var report_btn := UiKit.button(UiText.t("to_report"), 64)
	report_btn.name = "ReportButton"
	report_btn.custom_minimum_size.x = 150
	report_btn.pressed.connect(func(): navigate.emit("report"))
	_report_btn = report_btn
	header.add_child(report_btn)
	root.add_child(header)

	# Video panel, kept at 16:9 of the available width
	player = ClipPlayer.new()
	player.finished.connect(_refresh_play_button)
	root.add_child(player)
	root.resized.connect(func(): player.custom_minimum_size.y = root.size.x * 9.0 / 16.0)

	# Playback bar
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	_play_btn = UiKit.button(UiText.t("pause"), 64)
	_play_btn.custom_minimum_size.x = 88
	_play_btn.pressed.connect(_toggle_play)
	bar.add_child(_play_btn)
	_seek = HSlider.new()
	_seek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seek.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_seek.step = 0.01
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
	_time_label = UiKit.label("", 22, UiKit.TEXT_DIM, false)
	bar.add_child(_time_label)
	root.add_child(bar)

	var mark_btn := UiKit.button(UiText.t("mark"), 88)
	mark_btn.name = "MarkButton"
	mark_btn.add_theme_color_override("font_color", UiKit.ALERT)
	mark_btn.pressed.connect(_on_mark)
	_mark_btn = mark_btn
	mark_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mark_row := HBoxContainer.new()
	mark_row.add_theme_constant_override("separation", 12)
	mark_row.add_child(mark_btn)
	var hint_btn := UiKit.button(UiText.t("hint"), 88)
	hint_btn.name = "HintButton"
	hint_btn.custom_minimum_size.x = 170
	hint_btn.add_theme_color_override("font_color", UiKit.HINT)
	hint_btn.icon = UiKit.ad_icon(28)
	hint_btn.add_theme_constant_override("h_separation", 10)
	hint_btn.pressed.connect(open_hint)
	_hint_btn = hint_btn
	mark_row.add_child(hint_btn)
	root.add_child(mark_row)

	_toast = UiKit.label("", 24, UiKit.HINT, false)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.custom_minimum_size.y = 32
	root.add_child(_toast)

	# Camera tabs
	var cams := HBoxContainer.new()
	cams.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for cam in c.cameras:
		var cam_text := "%s\n%s" % [cam.get("label", ""), cam.get("name", "")]
		var b := UiKit.button(cam_text, 84)
		b.add_theme_font_size_override("font_size", 20)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cam_id := str(cam.get("id", ""))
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
		var slot := i
		b.pressed.connect(func(): select(current_camera, slot))
		grid.add_child(b)
		_slot_buttons.append(b)
	root.add_child(grid)
	_slots_grid = grid

	# Evidence board
	root.add_child(UiKit.label(UiText.t("board"), 24, UiKit.TEXT_DIM, false))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_board = UiKit.vbox(10)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_board)
	root.add_child(scroll)

	GameState.clue_found.connect(func(_id):
		_refresh_board()
		_markers.queue_redraw())
	_refresh_board()
	select(str(c.cameras[0].get("id", "")), 0)
	if not Settings.tutorial_done and not "--smoke" in OS.get_cmdline_user_args():
		start_guide.call_deferred()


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
	_markers.queue_redraw()
	_refresh_play_button()


func current_clip() -> Dictionary:
	return GameState.case_data.clip_at(current_camera, current_slot)


func _process(delta: float) -> void:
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
	if player.is_playing():
		_play_btn.text = UiText.t("pause")
	elif player.get_time() >= player.get_length() - 0.01:
		_play_btn.text = UiText.t("replay")
	else:
		_play_btn.text = UiText.t("play")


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
				GameState.clue_photos[r["clue"]] = snap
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
	_toast.text = text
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
		b.add_theme_color_override("font_color", UiKit.TEXT if seen else UiKit.TEXT_DIM)
		b.add_theme_stylebox_override("normal",
			UiKit.box(UiKit.ACCENT.darkened(0.6) if i == current_slot else UiKit.PANEL_LIGHT, 10, 14))


func _refresh_board() -> void:
	var c := GameState.case_data
	_count_label.text = UiText.t("evidence_count") % GameState.found_clues.size()
	for child in _board.get_children():
		child.queue_free()
	if GameState.found_clues.is_empty():
		_board.add_child(UiKit.label(UiText.t("board_empty"), 22, UiKit.TEXT_DIM))
		return
	for clue_id in GameState.found_clues:
		var clue := c.clue(clue_id)
		var card := Button.new()
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_theme_font_size_override("font_size", 22)
		card.text = "%s\n%s" % [clue.get("title", ""), clue.get("text", "")]
		card.icon = GameState.clue_photo(str(clue_id))
		card.expand_icon = false
		card.add_theme_constant_override("icon_max_width", 150)
		card.add_theme_constant_override("h_separation", 14)
		if UiKit.story_font():
			card.add_theme_font_override("font", UiKit.story_font())
		var clip := c.clip_by_id(str(clue.get("clip", "")))
		var cid := str(clue_id)
		card.pressed.connect(func(): show_clue_detail(cid))
		_board.add_child(card)


func _draw_markers() -> void:
	var clip := current_clip()
	var length := player.get_length()
	if clip.is_empty() or length <= 0.0:
		return
	# HSlider's grabber travels inside a small inset on both ends.
	var inset := 10.0
	var w := _markers.size.x - inset * 2.0
	var y := _markers.size.y * 0.5 - 16.0
	for a in clip.get("anomalies", []):
		var clue_id := str(a.get("clue", ""))
		if not GameState.found_at.has(clue_id):
			continue
		var t := clampf(float(GameState.found_at[clue_id]), 0.0, length)
		var x := inset + w * t / length
		var pts := PackedVector2Array([Vector2(x, y - 7), Vector2(x + 7, y), Vector2(x, y + 7), Vector2(x - 7, y)])
		_markers.draw_colored_polygon(pts, UiKit.ACCENT)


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
# It always costs one rewarded ad watched to the end. With no ad loaded the
# dialog says so and a new ad starts loading for the next try.

func open_hint() -> void:
	_close_hint()
	var box := UiKit.vbox(18)
	box.add_child(UiKit.story_label("★ " + UiText.t("hint_title"), 32, UiKit.HINT))
	var clue_id := GameState.next_hint_clue()
	if clue_id == "":
		box.add_child(UiKit.story_label(UiText.t("hint_none"), 26))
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
	player.pause()
	_refresh_play_button()
	Ads.show_rewarded(_on_hint_ad.bind(clue_id))


func _on_hint_ad(result: String, clue_id: String) -> void:
	if not is_inside_tree():
		return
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
	panel.add_child(content)
	center.add_child(panel)
	add_child(layer)
	return layer
