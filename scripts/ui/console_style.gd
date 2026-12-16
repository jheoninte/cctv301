class_name ConsoleStyle
extends RefCounted
## "Investigation desk" look: dark teal panels with cyan glow edges, angled
## action buttons, SVG icons and a pinned-photo desk background.
## Screens build with UiKit and call these helpers for the console-game finish.

const DEEP := Color("08161b")
const PANEL := Color(0.055, 0.125, 0.15, 0.92)
const PANEL_HI := Color(0.08, 0.17, 0.2, 0.95)
const EDGE := Color("2b4d58")
const CYAN := Color("5fd8e6")
const CYAN_DIM := Color("2f8f9c")
const RED := Color("d6343c")
const RED_DEEP := Color("5a1418")
const GOLD := Color("eac35a")
## Archive (old recorder) footage: pale silver, so it never reads as the gold hint colour.
const ARCHIVE := Color("c3cbcf")
const TEXT := Color("e9f1f2")
const TEXT_DIM := Color("8fa7ad")
const BG_PATH := "res://assets/ui/desk_bg.jpg"
const ICON_DIR := "res://assets/ui/icons/"

static var _icons := {}


static func icon(icon_name: String) -> Texture2D:
	if not _icons.has(icon_name):
		var p := ICON_DIR + icon_name + ".svg"
		_icons[icon_name] = load(p) if ResourceLoader.exists(p) else null
	return _icons[icon_name]


## Full-screen desk background (cover-fit), added as the first child.
static func add_background(parent: Control) -> TextureRect:
	var bg := TextureRect.new()
	bg.name = "DeskBackground"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(BG_PATH):
		bg.texture = load(BG_PATH)
	parent.add_child(bg)
	parent.move_child(bg, 0)
	return bg


## Panel with a thin edge and an optional outer glow.
static func panel(edge: Color = EDGE, glow: float = 0.0, bg: Color = PANEL, radius: int = 6, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(2)
	sb.border_color = edge
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	if glow > 0.0:
		sb.shadow_color = Color(edge, glow)
		sb.shadow_size = 10
	sb.anti_aliasing = true
	return sb


## Parallelogram style for primary actions (Mark / Hint / Report).
static func angled(bg: Color, edge: Color, glow: float = 0.0, skew: float = -0.16) -> StyleBoxFlat:
	var sb := panel(edge, glow, bg, 4, 14)
	sb.skew = Vector2(skew, 0)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	return sb


## Applies normal/hover/pressed/disabled boxes to a button.
static func style_button(b: BaseButton, normal: StyleBoxFlat, pressed: StyleBoxFlat = null) -> void:
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.08)
	var down := pressed if pressed else hover
	var dis := normal.duplicate() as StyleBoxFlat
	dis.bg_color = Color(normal.bg_color, normal.bg_color.a * 0.5)
	dis.border_color = Color(normal.border_color, 0.35)
	dis.shadow_size = 0
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## Button styled as a dark console panel; optional icon.
static func console_button(text: String, icon_name: String = "", min_h: int = 64) -> Button:
	var b := UiKit.button(text, min_h)
	style_button(b, panel(EDGE, 0.0, PANEL_HI, 6, 10), panel(CYAN, 0.35, Color(0.07, 0.24, 0.27, 0.95), 6, 10))
	set_icon(b, icon_name, 30)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_pressed_color", TEXT)
	b.add_theme_color_override("font_hover_color", TEXT)
	return b


## Compact controls share the console chrome and keep their localized action name.
static func action_icon(icon_name: String, label: String, side: int = 72) -> Button:
	var b := console_button("", icon_name, side)
	b.custom_minimum_size.x = side
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = label
	b.accessibility_name = label
	var focus_ring := panel(CYAN, 0.0, Color.TRANSPARENT, 6, 0)
	b.add_theme_stylebox_override("focus", focus_ring)
	return b


static func set_icon(b: Button, icon_name: String, size: int = 30, tint: Color = Color.WHITE) -> void:
	if icon_name == "":
		return
	b.icon = icon(icon_name)
	b.add_theme_constant_override("icon_max_width", size)
	b.add_theme_constant_override("h_separation", 12)
	b.add_theme_color_override("icon_normal_color", tint)
	b.add_theme_color_override("icon_hover_color", tint)
	b.add_theme_color_override("icon_pressed_color", tint)
	b.add_theme_color_override("icon_hover_pressed_color", tint)
	b.add_theme_color_override("icon_disabled_color", Color(tint, 0.4))


## Section heading in mincho with a short cyan underline.
static func heading(text: String, size: int = 30) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(UiKit.story_label(text, size, TEXT, false))
	var line := ColorRect.new()
	line.color = Color(CYAN, 0.6)
	line.custom_minimum_size = Vector2(72, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(line)
	return v


## Red angled call-to-action (start, submit, next) in the story font.
static func primary(b: Button, icon_name: String = "") -> Button:
	style_button(b, angled(Color(0.5, 0.06, 0.09, 0.96), RED, 0.5),
		angled(Color(0.7, 0.1, 0.12, 1.0), Color("ff6a6f"), 0.8))
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_font_size_override("font_size", 30)
	if UiKit.story_font():
		b.add_theme_font_override("font", UiKit.story_font())
	set_icon(b, icon_name, 32)
	return b
