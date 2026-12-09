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
var _last_scrub_ms := 0
const SCRUB_INTERVAL_MS := 90  # seek at most ~11 times/s while dragging


func _ready() -> void:
	var c := GameState.case_data
	var root := UiKit.vbox(14)
	add_child(UiKit.margin(root, 20))

	# Header
	var header := HBoxContainer.new()
	var title := UiKit.label(c.title, 28, UiKit.TEXT, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	header.add_child(title)
	_count_label = UiKit.label("", 24, UiKit.ACCENT, false)
	header.add_child(_count_label)
	var report_btn := UiKit.button(UiText.t("to_report"), 64)
	report_btn.name = "ReportButton"
	report_btn.custom_minimum_size.x = 150
	report_btn.pressed.connect(func(): navigate.emit("report"))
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
	_time_label = UiKit.label("", 22, UiKit.TEXT_DIM, false)
	bar.add_child(_time_label)
	root.add_child(bar)

	var mark_btn := UiKit.button(UiText.t("mark"), 88)
	mark_btn.name = "MarkButton"
	mark_btn.add_theme_color_override("font_color", UiKit.ALERT)
	mark_btn.pressed.connect(_on_mark)
	root.add_child(mark_btn)

	_toast = UiKit.label("", 24, UiKit.HINT, false)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.custom_minimum_size.y = 32
	root.add_child(_toast)

	# Camera tabs
	var cams := HBoxContainer.new()
	cams.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for cam in c.cameras:
		var b := UiKit.button("%s\n%s" % [cam.get("label", ""), cam.get("name", "")], 84)
		b.add_theme_font_size_override("font_size", 20)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cam_id := str(cam.get("id", ""))
		b.pressed.connect(func(): select(cam_id, current_slot))
		cams.add_child(b)
		_camera_buttons[cam_id] = b
	root.add_child(cams)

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

	# Evidence board
	root.add_child(UiKit.label(UiText.t("board"), 24, UiKit.TEXT_DIM, false))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_board = UiKit.vbox(10)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_board)
	root.add_child(scroll)

	GameState.clue_found.connect(func(_id): _refresh_board())
	_refresh_board()
	select(str(c.cameras[0].get("id", "")), 0)


func select(camera_id: String, slot: int) -> void:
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
	player.seek(value)


func _on_seek_end(_changed: bool) -> void:
	_seeking = false
	player.seek(_seek.value)


func _on_mark() -> void:
	var r := GameState.mark(current_clip(), player.get_time())
	match r["status"]:
		"new":
			player.flash(UiKit.ACCENT, true)
			_show_toast(UiText.t("mark_new") % GameState.case_data.clue(r["clue"]).get("title", ""), UiKit.ACCENT)
			_refresh_slots()
		"already":
			player.flash(UiKit.TEXT_DIM, false)
			_show_toast(UiText.t("mark_already"), UiKit.TEXT_DIM)
		_:
			player.flash(UiKit.ALERT, false)
			_show_toast(UiText.t("mark_none"), UiKit.HINT)


func _show_toast(text: String, color: Color = UiKit.HINT) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	_toast_left = 2.5


func _refresh_slots() -> void:
	var c := GameState.case_data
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
		card.text = "◆ %s\n%s" % [clue.get("title", ""), clue.get("text", "")]
		var clip := c.clip_by_id(str(clue.get("clip", "")))
		card.pressed.connect(func(): select(str(clip.get("camera", "")), int(clip.get("slot", 0))))
		_board.add_child(card)
