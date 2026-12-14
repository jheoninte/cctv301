class_name UiKit
extends RefCounted
## Small helpers so screens can build their UI in code with a consistent look.

const BG := Color("0d1012")
const PANEL := Color("171c1f")
const PANEL_LIGHT := Color("222a2e")
const TEXT := Color("e6ece8")
const TEXT_DIM := Color("8a9a94")
const ACCENT := Color("5fd8e6")  # monitor cyan (was CCTV green)
const ALERT := Color("e0453a")  # REC red
const HINT := Color("f0c24b")
const FONT_PATH := "res://assets/fonts/NotoSansJP-Subset.ttf"
const MONO_PATH := "res://assets/fonts/JetBrainsMono-Medium.ttf"
const STORY_PATH := "res://assets/fonts/ShipporiMinchoB1-Subset.ttf"

const INTERNATIONAL_FONT := "res://assets/fonts/NotoSans-International.ttf"
const THAI_FONT := "res://assets/fonts/NotoSansThai-International.ttf"
const ARABIC_FONT := "res://assets/fonts/NotoSansArabic-International.ttf"

static var _ui_font: Font
static var _mono_font: Font
static var _story_font: Font


## Korean / Chinese fonts (tools/subset_l10n_fonts.py), used first when the
## game runs in that language; Japanese fonts stay as the fallback.
const LANG_UI := {
	"ar": ARABIC_FONT,
	"th": THAI_FONT,
	"ko": "res://assets/fonts/NotoSansKR-Subset.ttf",
	"zh_CN": "res://assets/fonts/NotoSansSC-Subset.ttf",
	"zh_TW": "res://assets/fonts/NotoSansTC-Subset.ttf",
}
const LANG_STORY := {
	"ko": "res://assets/fonts/NotoSerifKR-Subset.ttf",
	"zh_CN": "res://assets/fonts/NotoSerifSC-Subset.ttf",
	"zh_TW": "res://assets/fonts/NotoSerifTC-Subset.ttf",
}


## Bundled UI font: Noto Sans JP (OFL), or Noto Sans KR/SC/TC first for those
## languages with Noto Sans JP behind it. Null if the file is missing.
static func ui_font() -> Font:
	if _ui_font == null and ResourceLoader.exists(FONT_PATH):
		var v := FontVariation.new()
		v.base_font = load(FONT_PATH)
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
		_ui_font = v
		var lang_path: String = LANG_UI.get(L10n.current(), INTERNATIONAL_FONT if uses_international_fonts() else "")
		if lang_path != "" and ResourceLoader.exists(lang_path):
			var f: FontFile = load(lang_path).duplicate()
			f.fallbacks = [v]
			_ui_font = f
	return _ui_font


## Monospace font for the CCTV overlay (JetBrains Mono, OFL), falling back to
## the UI font for Japanese camera names.
static func mono_font() -> Font:
	if _mono_font == null and ResourceLoader.exists(MONO_PATH):
		var f: FontFile = load(MONO_PATH).duplicate()
		var ui := ui_font()
		if ui:
			f.fallbacks = [ui]
		_mono_font = f
	return _mono_font


## Mincho font for story text (prologue, briefing, verdicts; Noto Serif for
## Korean / Chinese), falling back to
## the UI font for any character missing from the subset.
static func story_font() -> Font:
	if uses_international_fonts():
		return ui_font()
	var path: String = LANG_STORY.get(L10n.current(), STORY_PATH)
	if _story_font == null and ResourceLoader.exists(path):
		var f: FontFile = load(path).duplicate()
		var ui := ui_font()
		if ui:
			f.fallbacks = [ui]
		_story_font = f
	return _story_font


static func uses_international_fonts() -> bool:
	return L10n.current() not in ["ja", "ko", "en", "zh_CN", "zh_TW"]


## Shrinks a single-line label's font (down to min_size) whenever its text is
## wider than the label, e.g. a long English case title in a narrow header.
static func fit_width(l: Label, min_size: int = 20) -> void:
	var base := l.get_theme_font_size("font_size")
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var fit := func():
		var font := l.get_theme_font("font")
		var size := base
		while size > min_size and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > l.size.x:
			size -= 1
		l.add_theme_font_size_override("font_size", size)
	l.resized.connect(fit)


## Label in the story font.
static func story_label(text: String, size: int = 28, color: Color = TEXT, wrap: bool = true) -> Label:
	var l := label(text, size, color, wrap)
	if story_font():
		l.add_theme_font_override("font", story_font())
	return l


static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = text_px(26)  # buttons, pickers: follow オプション > 文字の大きさ
	if ui_font():
		th.default_font = ui_font()
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_color", "Button", ConsoleStyle.TEXT)
	th.set_color("font_hover_color", "Button", ConsoleStyle.TEXT)
	th.set_color("font_pressed_color", "Button", ConsoleStyle.TEXT)
	th.set_color("font_disabled_color", "Button", Color(ConsoleStyle.TEXT_DIM, 0.6))
	var normal := ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL_HI, 6, 14)
	var hover := ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.0, ConsoleStyle.PANEL_HI.lightened(0.06), 6, 14)
	var down := ConsoleStyle.panel(ConsoleStyle.CYAN, 0.4, Color(0.07, 0.24, 0.27, 0.95), 6, 14)
	var dis := ConsoleStyle.panel(Color(ConsoleStyle.EDGE, 0.4), 0.0, Color(ConsoleStyle.PANEL, 0.5), 6, 14)
	for t in ["Button", "OptionButton"]:
		th.set_stylebox("normal", t, normal)
		th.set_stylebox("hover", t, hover)
		th.set_stylebox("pressed", t, down if t == "Button" else normal)
		th.set_stylebox("hover_pressed", t, down if t == "Button" else hover)
		th.set_stylebox("disabled", t, dis)
		th.set_stylebox("focus", t, StyleBoxEmpty.new())
	th.set_color("font_color", "OptionButton", ConsoleStyle.TEXT)
	# Dropdown list of an OptionButton: console panel, roomy rows, cyan hover.
	th.set_stylebox("panel", "PopupMenu", ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.35, Color(0.04, 0.1, 0.12, 0.98), 8, 10))
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(0.07, 0.24, 0.27, 1.0)
	hov.set_corner_radius_all(6)
	th.set_stylebox("hover", "PopupMenu", hov)
	th.set_font_size("font_size", "PopupMenu", text_px(28))
	th.set_color("font_color", "PopupMenu", ConsoleStyle.TEXT)
	th.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	th.set_color("font_disabled_color", "PopupMenu", ConsoleStyle.TEXT_DIM)
	th.set_constant("v_separation", "PopupMenu", 22)
	th.set_constant("item_start_padding", "PopupMenu", 18)
	var blank := ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	th.set_icon("radio_unchecked", "PopupMenu", blank)
	th.set_icon("radio_checked", "PopupMenu", blank)
	th.set_constant("item_end_padding", "PopupMenu", 18)
	th.set_stylebox("panel", "PanelContainer", ConsoleStyle.panel(ConsoleStyle.EDGE, 0.0, ConsoleStyle.PANEL, 8, 16))
	return th


static func box(color: Color, radius: int = 10, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


## オプション > 文字の大きさ: body text (sizes up to 30) grows; headings stay.
const TEXT_SCALES := [1.0, 1.15]  # 標準, 大


static func text_px(size: int) -> int:
	if size > 30:
		return size
	# Looked up at run time: unit tests (--script) compile UiKit without autoloads.
	var tree := Engine.get_main_loop() as SceneTree
	var settings: Node = tree.root.get_node_or_null("Settings") if tree else null
	if settings == null:
		return size
	return roundi(size * float(TEXT_SCALES[clampi(int(settings.get("text_size")), 0, TEXT_SCALES.size() - 1)]))


## Drop cached fonts after a language change (they pick per-language files).
static func reset_fonts() -> void:
	_ui_font = null
	_mono_font = null
	_story_font = null


## Captures the complete tap so dismissal never forwards it to the screen below.
static func modal_backdrop(color: Color, dismiss: Callable) -> ColorRect:
	var dim := ColorRect.new()
	dim.name = "ModalBackdrop"
	dim.color = color
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tap := {"origin": Vector2.INF}
	dim.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				tap.origin = event.position
			else:
				if not event.is_canceled() and event.position.distance_to(tap.origin) <= 12.0:
					dismiss.call()
				tap.origin = Vector2.INF
		elif event is InputEventMouseMotion and event.position.distance_to(tap.origin) > 12.0:
			tap.origin = Vector2.INF)
	return dim


static func centered_modal(content: Control, dismiss: Callable) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(modal_backdrop(Color(0, 0, 0, 0.6), dismiss))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size.x = 600
	panel.add_theme_stylebox_override("panel", ConsoleStyle.panel(ConsoleStyle.CYAN_DIM, 0.35, Color(0.04, 0.1, 0.12, 0.97), 8, 28))
	panel.add_child(content)
	center.add_child(panel)
	return layer


static func vertical_scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.scroll_deadzone = 12
	scroll.child_entered_tree.connect(_pass_scroll_input)
	return scroll


## Keep controls clickable while allowing the native scroll container to see the
## press and drag. Its scroll-begin notification cancels pending button taps.
static func _pass_scroll_input(node: Node) -> void:
	var control := node as Control
	if control == null or control not in control.get_parent().get_children():
		return  # Internal scrollbars and popup windows keep their own input handling.
	if control.mouse_filter == Control.MOUSE_FILTER_STOP:
		control.mouse_filter = Control.MOUSE_FILTER_PASS
	if not control.child_entered_tree.is_connected(_pass_scroll_input):
		control.child_entered_tree.connect(_pass_scroll_input)
		for child in control.get_children():
			_pass_scroll_input(child)


static func label(text: String, size: int = 26, color: Color = TEXT, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = L10n.keep_tail(text) if wrap else text
	l.add_theme_font_size_override("font_size", text_px(size))
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func copyright_label(size: int = 18) -> Label:
	var notice := label(UiText.t("copyright"), size, Color(TEXT_DIM, 0.75), false)
	notice.name = "Copyright"
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.text_direction = Control.TEXT_DIRECTION_LTR
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return notice


static func button(text: String, min_height: int = 84) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_height)
	b.pressed.connect(func(): click(b))
	return b


## "Video ad" mark: a rounded screen with a play triangle cut out, drawn in
## code so it does not depend on an emoji font. Used before hint buttons.
static func ad_icon(height: int = 30, color: Color = HINT) -> ImageTexture:
	var w := int(round(height * 1.4))
	var h := height
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := h * 0.22
	# Triangle (cut out): points left-top, left-bottom, right-middle.
	var a := Vector2(w * 0.40, h * 0.26)
	var b := Vector2(w * 0.40, h * 0.74)
	var c := Vector2(w * 0.66, h * 0.50)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			# Rounded rectangle coverage.
			var qx := maxf(maxf(r - p.x, p.x - (w - r)), 0.0)
			var qy := maxf(maxf(r - p.y, p.y - (h - r)), 0.0)
			var inside := Vector2(qx, qy).length() <= r
			if not inside:
				continue
			var in_tri := _side(p, a, b) <= 0.0 and _side(p, b, c) <= 0.0 and _side(p, c, a) <= 0.0
			if not in_tri:
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)


static func _side(p: Vector2, a: Vector2, b: Vector2) -> float:
	return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)


## Plays the UI tap sound (via the Sfx autoload, if it is running).
static func click(from: Node) -> void:
	var sfx := from.get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("click")
	var haptics := from.get_node_or_null("/root/Haptics")
	if haptics:
		haptics.play("tap")


## Insets (in viewport units) that keep content clear of the notch / Dynamic
## Island and the home indicator. `-- --safe-top=N --safe-bottom=N` fakes them
## on desktop for screenshots.
static func safe_insets() -> Vector2:
	var top := 0.0
	var bottom := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--safe-top="):
			top = float(a.trim_prefix("--safe-top="))
		elif a.begins_with("--safe-bottom="):
			bottom = float(a.trim_prefix("--safe-bottom="))
	if top > 0.0 or bottom > 0.0:
		return Vector2(top, bottom)
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return Vector2.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if win.y <= 0.0 or safe.size.y <= 0:
		return Vector2.ZERO
	var k := tree.root.get_visible_rect().size.y / win.y
	return Vector2(maxf(safe.position.y, 0.0) * k, maxf(win.y - safe.end.y, 0.0) * k)


## Full-screen root margin for a screen: `pad` on every side plus the safe-area insets.
static func screen_margin(child: Control, pad: int = 28) -> MarginContainer:
	var m := margin(child, pad)
	var ins := safe_insets()
	m.add_theme_constant_override("margin_top", pad + int(ins.x))
	m.add_theme_constant_override("margin_bottom", pad + int(ins.y))
	return m


static func margin(child: Control, pad: int = 28) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.add_child(child)
	return m


static func vbox(sep: int = 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
