class_name ClipPlayer
extends Control
## Shows one CCTV clip with the camera overlay (camera name, timestamp, REC).
## Plays the .ogv if it exists; otherwise runs a procedural placeholder with the
## same interface, so the rest of the game works before any Veo clip exists.
##
## Timestamp and camera label are drawn here, not burned into the video:
## generated video can't render stable digits, and this keeps clips reusable.

signal finished

var _clip: Dictionary = {}
var _length := 8.0
var _position := 0.0
var _watched_until := 0.0
var track_evidence_frames := false
var recent_evidence_frames: Dictionary = {}
var _playing := false
var _use_video := false
var _no_recording := false
## Playback speed: 1.0, or 0.5 for slow motion.
var speed := 1.0
var _base_unix := 0  # unix time of the clip's first frame (for the timestamp)
## Optional jump of the on-screen clock (camera switched off for a while):
## from _jump_at seconds on, the clock reads _jump_unix + (position - _jump_at).
var _jump_at := -1.0
var _jump_unix := 0
var _cut: ColorRect  # short black frame where the clock jumps

var _bg: ColorRect
var _keyframe: TextureRect
var _video: VideoStreamPlayer
var _caption: Label
var _cam_label: Label
var _time_label: Label
var _rec: Label
var _placeholder_tag: Label
var _noise_t := 0.0
var _flash: Panel
var _flash_tween: Tween


func _init() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	clip_contents = true
	_bg = ColorRect.new()
	_bg.color = Color("10170f")
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_keyframe = TextureRect.new()
	_keyframe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_keyframe.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_keyframe.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_keyframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_keyframe)

	_video = VideoStreamPlayer.new()
	_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video.expand = true
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.finished.connect(_on_video_finished)
	add_child(_video)

	_caption = UiKit.label("", 22, Color(0.85, 0.95, 0.88, 0.9))
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption.offset_left = 28
	_caption.offset_right = -28
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)

	_placeholder_tag = UiKit.label(UiText.t("placeholder"), 18, UiKit.HINT, false)
	_placeholder_tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	_placeholder_tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_placeholder_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_placeholder_tag)

	_cam_label = _overlay_label(Control.PRESET_TOP_LEFT)
	_time_label = _overlay_label(Control.PRESET_TOP_RIGHT)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rec = _overlay_label(Control.PRESET_BOTTOM_RIGHT)
	_rec.text = "● REC"
	_rec.add_theme_color_override("font_color", UiKit.ALERT)
	_rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_cut = ColorRect.new()
	_cut.color = Color(0.02, 0.03, 0.02)
	_cut.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut.visible = false
	add_child(_cut)
	move_child(_cut, _caption.get_index())

	# Border + tint shown briefly after a mark (see flash()).
	_flash = Panel.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.modulate.a = 0.0
	add_child(_flash)


func _overlay_label(preset: int) -> Label:
	var l := UiKit.label("", 20, Color(0.92, 0.96, 0.92, 0.95), false)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	if UiKit.mono_font():
		l.add_theme_font_override("font", UiKit.mono_font())
	l.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 12)
	if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]:
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]:
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## camera: case camera dict. slot_time: "23:40". date: "2026/12/06" (night of the case).
## Clock options (see docs/CASE_FORMAT.md): clip "start" ("HH:MM:SS", real time of the
## first frame, default slot_time), clip "datetime" ("YYYY-MM-DDTHH:MM:SS",
## overrides the case date and start), camera "clock_offset" (seconds the camera's own
## clock is off, -420 = 7 min slow), clip "time_jump" {"at": seconds, "to": "HH:MM:SS"}.
func set_clip(clip: Dictionary, camera: Dictionary, slot_time: String, date: String,
		video_path: String, keyframe_path: String, show_caption: bool) -> void:
	if _flash_tween:
		_flash_tween.kill()
		_flash_tween = null
	_flash.modulate.a = 0.0
	_clip = clip
	_no_recording = bool(clip.get("no_signal", false))
	_length = 0.0 if _no_recording else float(clip.get("duration", 8.0))
	_position = 0.0
	_watched_until = 0.0
	recent_evidence_frames.clear()
	_playing = false
	var clock := _recording_clock(clip, camera, slot_time, date)
	_base_unix = clock.base
	_jump_at = clock.jump_at
	_jump_unix = clock.jump_unix
	_cam_label.text = "%s  %s" % [camera.get("label", ""), camera.get("name", "")]

	_keyframe.texture = load(keyframe_path) if keyframe_path != "" and not _no_recording else null

	_use_video = false
	_video.stop()
	_video.stream = null
	_video.paused = false  # play() does not clear a pause left over from the previous clip
	if video_path != "" and not _no_recording:
		var stream: VideoStream = load(video_path)
		if stream:
			_video.stream = stream
			_use_video = true
	_video.visible = _use_video
	_placeholder_tag.visible = not _use_video and not _no_recording
	var desc := str(clip.get("desc", ""))
	if _no_recording:
		_caption.text = UiText.t("no_recording")
		_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_bg.color = Color.BLACK
		_rec.hide()
	elif _use_video:
		_caption.text = desc if show_caption else ""
		_caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	else:
		_caption.text = "[clip %s]\n%s" % [clip.get("id", "?"), desc]
		_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_update_overlay()


## The current picture without overlays, 320x180 (video frame, else keyframe).
func snapshot() -> Texture2D:
	var img: Image = null
	if _use_video and _video.get_video_texture():
		img = _video.get_video_texture().get_image()
	if (img == null or img.is_empty()) and _keyframe.texture:
		img = _keyframe.texture.get_image()
	if img == null or img.is_empty():
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(img)


## Silence the footage's own sound (title screen loops under music).
func set_speed(s: float) -> void:
	speed = s
	_video.speed_scale = s


func set_muted(muted: bool) -> void:
	_video.volume_db = -80.0 if muted else 0.0


func play() -> void:
	if _no_recording:
		return
	if _position >= _length - 0.01:
		seek(0.0)
	_playing = true
	if _use_video:
		if _video.is_playing():
			_video.paused = false
		else:
			_video.play()
			if _position > 0.0:
				_video.stream_position = _position


func pause() -> void:
	_playing = false
	if _use_video:
		_video.paused = true


func is_playing() -> bool:
	return _playing


func get_time() -> float:
	return _position


func get_length() -> float:
	return _length


func watched_to_end() -> bool:
	return _watched_until >= _length - 0.25


func seek(t: float) -> void:
	recent_evidence_frames.clear()
	_position = clampf(t, 0.0, _length)
	if _use_video:
		# The stream must be open to seek (it closes after the clip ends).
		# Theora seeking needs Godot 4.5+ (4.4 ignores it with a warning).
		if not _video.is_playing():
			_video.play()
		_video.paused = not _playing
		_video.stream_position = _position
	_update_overlay()


func _process(delta: float) -> void:
	if _playing:
		var previous := _position
		if _use_video:
			_position = minf(_video.stream_position, _length)
		else:
			_position = minf(_position + delta * speed, _length)
		if track_evidence_frames:
			if _position < previous or _position - previous > maxf(0.15, delta * speed * 3.0):
				recent_evidence_frames.clear()
			elif _position > previous:
				_capture_evidence_frames()
		if previous <= _watched_until + 0.05 and _position - previous <= maxf(0.15, delta * speed * 3.0):
			_watched_until = maxf(_watched_until, _position)
		if not _use_video:
			if _position >= _length:
				_playing = false
				finished.emit()
	if not _use_video and not _no_recording:
		# Cheap "live signal" flicker for placeholder footage.
		_noise_t += delta
		var v := 0.06 + 0.015 * sin(_noise_t * 31.0) + randf() * 0.01
		_bg.color = Color(v * 0.8, v * 1.2, v * 0.9)
	_rec.visible = _playing and fmod(Time.get_ticks_msec() / 500.0, 2.0) < 1.0
	_update_overlay()


func _capture_evidence_frames() -> void:
	var anomalies: Array = _clip.get("anomalies", [])
	var photo: Texture2D
	var captured := false
	for i in anomalies.size():
		var anomaly: Dictionary = anomalies[i]
		if anomaly.get("requires_full_view", false) or _position < float(anomaly["start"]) \
				or _position > float(anomaly["end"]):
			continue
		var last: Dictionary = recent_evidence_frames.get(i, {})
		if _position - float(last.get("time", -1.0)) < 0.12:
			continue
		if not captured:
			photo = snapshot()
			captured = true
		recent_evidence_frames[i] = {"time": _position, "photo": photo}


func _on_video_finished() -> void:
	_playing = false
	_position = _length
	finished.emit()


func _update_overlay() -> void:
	_time_label.text = _format_unix(clock_unix())
	_cut.visible = _jump_at >= 0.0 and _position >= _jump_at and _position < _jump_at + CUT_LENGTH


const CUT_LENGTH := 0.35


## Unix time shown by the camera clock at the current position.
func clock_unix() -> int:
	return _clock_at(_base_unix, _jump_at, _jump_unix, _position)


## Show the same timestamp on a saved photo as the camera showed when it was marked.
static func recorded_timestamp(clip: Dictionary, camera: Dictionary, slot_time: String, date: String, position: float) -> String:
	var clock := _recording_clock(clip, camera, slot_time, date)
	return _format_unix(_clock_at(clock.base, clock.jump_at, clock.jump_unix, position))


static func _recording_clock(clip: Dictionary, camera: Dictionary, slot_time: String, date: String) -> Dictionary:
	var offset := int(camera.get("clock_offset", 0))
	var recording_date := date
	var recording_time := str(clip.get("start", slot_time))
	var next_morning: bool = not clip.get("same_day", false)
	var datetime := str(clip.get("datetime", "")).split("T")
	if datetime.size() == 2:
		recording_date = datetime[0].replace("-", "/")
		recording_time = datetime[1]
		next_morning = false
	var clock := {
		"base": _compute_base_unix(recording_date, recording_time, next_morning) + offset,
		"jump_at": -1.0,
		"jump_unix": 0,
	}
	var jump: Dictionary = clip.get("time_jump", {})
	if not jump.is_empty():
		clock.jump_at = float(jump.get("at", 0.0))
		clock.jump_unix = _compute_base_unix(recording_date, str(jump.get("to", "")), next_morning) + offset
	return clock


static func _clock_at(base: int, jump_at: float, jump_unix: int, position: float) -> int:
	if jump_at >= 0.0 and position >= jump_at:
		return jump_unix + int(position - jump_at)
	return base + int(position)


static func _format_unix(unix: int) -> String:
	var dt := Time.get_datetime_dict_from_unix_time(unix)
	return "%04d/%02d/%02d %02d:%02d:%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second]



## "翌HH:MM" is the day after the case date. Otherwise, in a night case
## (next_morning true) slots before noon belong to the morning after the case date.
static func _compute_base_unix(date: String, slot_time: String, next_morning: bool = true) -> int:
	var d := date.split("/")
	var next_day := slot_time.begins_with(CaseData.NEXT_DAY_PREFIX)
	var hm := slot_time.trim_prefix(CaseData.NEXT_DAY_PREFIX).split(":")
	if d.size() != 3 or hm.size() < 2 or hm.size() > 3:
		return 0
	var unix := Time.get_unix_time_from_datetime_dict({
		"year": int(d[0]), "month": int(d[1]), "day": int(d[2]),
		"hour": int(hm[0]), "minute": int(hm[1]), "second": int(hm[2]) if hm.size() == 3 else 0,
	})
	if next_day or (next_morning and int(hm[0]) < 12):
		unix += 86400
	return int(unix)


## Brief colored border + tint over the footage, used as mark feedback.
func flash(color: Color, strong: bool = true) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(color, 0.22 if strong else 0.10)
	sb.border_color = color
	sb.set_border_width_all(8 if strong else 4)
	_flash.add_theme_stylebox_override("panel", sb)
	if _flash_tween:
		_flash_tween.kill()
	_flash.modulate.a = 1.0
	_flash_tween = create_tween()
	if strong:
		_flash_tween.tween_property(_flash, "modulate:a", 0.35, 0.12)
		_flash_tween.tween_property(_flash, "modulate:a", 1.0, 0.12)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, 0.6)
