class_name ShareCard
extends RefCounted
## The spoiler-free result image a player can post after solving a case
## (Instagram, X, LINE...): case number and title, a still from the first camera,
## the 解決 seal with the rank, attempts and investigation time, the app's name
## and hashtag. 1080 x 1350 (4:5) suits both a feed post and a story.

const SIZE := Vector2i(1080, 1350)
const PLUGIN := "Share"
const FILE := "user://share/result.png"
## Link in the share text (the publisher's App Store page, as jun asked).
const STORE_URL := "https://apps.apple.com/us/developer/interest-inc/id1499448462"


## info: {case_number, title, keyframe, rank, attempts, time}
static func build(info: Dictionary) -> Control:
	var root := Control.new()
	root.name = "ShareCard"
	root.size = Vector2(SIZE)
	var bg := TextureRect.new()
	bg.texture = load(ConsoleStyle.BG_PATH)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(SIZE)
	root.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.06, 0.72)
	shade.size = Vector2(SIZE)
	root.add_child(shade)

	var frame := Panel.new()
	frame.position = Vector2(36, 36)
	frame.size = Vector2(SIZE) - Vector2(72, 72)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0, 0, 0, 0)
	fsb.border_color = Color(ConsoleStyle.CYAN_DIM, 0.8)
	fsb.set_border_width_all(3)
	fsb.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", fsb)
	root.add_child(frame)

	var head := _label("CASE %s　FILE CLOSED" % str(info.get("case_number", "")), 34, ConsoleStyle.CYAN, UiKit.mono_font())
	head.position = Vector2(84, 84)
	root.add_child(head)

	# A still from the first camera, like a photo pinned to the file.
	var photo := Panel.new()
	photo.position = Vector2(84, 150)
	photo.size = Vector2(912, 540)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("e9e4d8")
	psb.set_corner_radius_all(4)
	psb.shadow_color = Color(0, 0, 0, 0.6)
	psb.shadow_size = 18
	photo.add_theme_stylebox_override("panel", psb)
	photo.rotation = deg_to_rad(-1.5)
	root.add_child(photo)
	var still := TextureRect.new()
	still.texture = info.get("keyframe") as Texture2D
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	still.position = Vector2(18, 18)
	still.size = Vector2(876, 504)
	still.modulate = Color(0.85, 1.0, 0.92)
	photo.add_child(still)
	var rec := _label("● REC", 30, ConsoleStyle.RED, UiKit.mono_font())
	rec.position = Vector2(40, 34)
	photo.add_child(rec)

	# Title and stats stack on the left; the seal sits to their right.
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 28)
	info_box.position = Vector2(84, 730)
	info_box.size = Vector2(600, 0)
	root.add_child(info_box)
	var title := _label(str(info.get("title", "")), 72, ConsoleStyle.TEXT, UiKit.story_font())
	title.custom_minimum_size.x = 600
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	info_box.add_child(title)
	var stats := _label("%s\n%s" % [UiText.t("share_attempts") % int(info.get("attempts", 0)),
		UiText.t("share_time") % str(info.get("time", ""))], 36, ConsoleStyle.TEXT_DIM, UiKit.ui_font())
	info_box.add_child(stats)

	root.add_child(_seal(str(info.get("rank", ""))))

	var line := ColorRect.new()
	line.color = Color(ConsoleStyle.CYAN_DIM, 0.6)
	line.position = Vector2(84, 1120)
	line.size = Vector2(912, 2)
	root.add_child(line)
	var kicker := UiText.t("app_title_kicker")
	var app_name := UiText.t("app_title") if kicker == "-" else "%s %s" % [kicker, UiText.t("app_title")]
	var logo := _label(app_name, 52, ConsoleStyle.TEXT, UiKit.story_font())
	logo.position = Vector2(84, 1150)
	root.add_child(logo)
	var tag := _label(UiText.t("share_hashtag"), 32, ConsoleStyle.CYAN, UiKit.ui_font())
	tag.position = Vector2(84, 1232)
	root.add_child(tag)
	return root


static func _seal(rank: String) -> Control:
	var seal := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ConsoleStyle.RED, 0.08)
	sb.border_color = UiKit.ALERT
	sb.set_border_width_all(10)
	sb.set_corner_radius_all(26)
	sb.set_content_margin_all(20)
	seal.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	seal.add_child(box)
	var word_text := UiText.t("solved_stamp")
	var word := _label(word_text, 96 if word_text.length() <= 2 else 50, UiKit.ALERT, UiKit.story_font())
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(word)
	var rk := _label(UiText.t("rank") % rank, 44, UiKit.ALERT, UiKit.story_font())
	rk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rk)
	# A fixed box on the right, turned as a whole, keeps the seal inside the frame.
	var holder := CenterContainer.new()
	holder.position = Vector2(680, 790)
	holder.size = Vector2(300, 280)
	holder.pivot_offset = holder.size / 2.0
	holder.rotation = deg_to_rad(-12.0)
	holder.add_child(seal)
	return holder


static func _label(text: String, size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l


## Draw the card off screen and return it as an image (null without a renderer).
static func render(host: Node, info: Dictionary) -> Image:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(build(info))
	host.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image() if is_instance_valid(vp) else null
	if is_instance_valid(vp):
		host.remove_child(vp)
		vp.queue_free()
	if img == null or img.is_empty():
		return null
	return img


## The facts for the case just solved.
static func info_for_current_case(rank: String) -> Dictionary:
	var c := GameState.case_data
	var number := str(c.id).trim_prefix("case")
	var kf := c.keyframe_path(str(c.cameras[0].get("id", ""))) if not c.cameras.is_empty() else ""
	return {
		"case_number": number,
		"title": c.title,
		"keyframe": load(kf) if kf != "" and ResourceLoader.exists(kf) else null,
		"rank": rank,
		"attempts": GameState.attempts,
		"time": GameState.format_play_time(GameState.play_seconds),
	}


## The message that goes with the image: result, hashtag and the App Store link.
static func message(info: Dictionary) -> String:
	return "%s %s\n%s" % [UiText.t("share_text") % [str(info.get("title", "")), str(info.get("rank", "")), str(info.get("time", ""))],
		UiText.t("share_hashtag"), STORE_URL]


## Save the image and open the share sheet (iOS). Returns "shared", "saved" or "failed".
static func share(img: Image, text: String) -> String:
	if img == null:
		return "failed"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FILE.get_base_dir()))
	if img.save_png(FILE) != OK:
		return "failed"
	if Engine.has_singleton(PLUGIN):
		Engine.get_singleton(PLUGIN).share_image(ProjectSettings.globalize_path(FILE), text)
		return "shared"
	return "saved"
