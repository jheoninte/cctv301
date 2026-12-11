class_name Coach
extends Control
## Guided-tutorial spotlight: dims the screen except one rectangle, draws a
## pulsing ring around it and shows a short speech bubble.
## When blocking, only the spotlit area receives taps.

signal continued

var bubble: PanelContainer
var text_label: Label
var ok_button: Button
var _dims: Array[ColorRect] = []
var _ring: Panel
var _ring_tween: Tween


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	for i in 4:
		var d := ColorRect.new()
		d.color = Color(0, 0, 0, 0.62)
		d.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(d)
		_dims.append(d)
	_ring = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = UiKit.HINT
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(14)
	_ring.add_theme_stylebox_override("panel", sb)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	bubble = PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", UiKit.box(Color("efeae0"), 12, 18))
	bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := UiKit.vbox(10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(v)
	text_label = UiKit.story_label("", 26, Color("1d1d1d"))
	text_label.custom_minimum_size.x = 620
	v.add_child(text_label)
	ok_button = ConsoleStyle.action_icon("check_on", UiText.t("coach_ok"))
	ok_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok_button.pressed.connect(func(): continued.emit())
	v.add_child(ok_button)
	add_child(bubble)


## Spotlight rect (global coords) with text. blocking: only the rect is tappable.
## with_ok: show an OK button that emits `continued`.
func focus(rect: Rect2, text: String, blocking: bool = true, with_ok: bool = false) -> void:
	visible = true
	var vp := get_viewport_rect().size
	text_label.custom_minimum_size.x = minf(620.0, maxf(0.0, vp.x - 76.0))
	bubble.mouse_filter = Control.MOUSE_FILTER_STOP if blocking else Control.MOUSE_FILTER_IGNORE
	var r := rect.grow(8)
	var a := 0.62 if blocking else 0.0
	_place(_dims[0], Rect2(0, 0, vp.x, r.position.y), a)
	_place(_dims[1], Rect2(0, r.end.y, vp.x, vp.y - r.end.y), a)
	_place(_dims[2], Rect2(0, r.position.y, r.position.x, r.size.y), a)
	_place(_dims[3], Rect2(r.end.x, r.position.y, vp.x - r.end.x, r.size.y), a)
	for d in _dims:
		d.mouse_filter = Control.MOUSE_FILTER_STOP if blocking else Control.MOUSE_FILTER_IGNORE
	_ring.position = r.position
	_ring.size = r.size
	if _ring_tween:
		_ring_tween.kill()
	_ring.modulate.a = 1.0
	_ring_tween = create_tween().set_loops()
	_ring_tween.tween_property(_ring, "modulate:a", 0.25, 0.55)
	_ring_tween.tween_property(_ring, "modulate:a", 1.0, 0.55)

	text_label.text = L10n.keep_tail(text)
	ok_button.visible = with_ok
	bubble.reset_size()
	var bs := bubble.get_combined_minimum_size()
	var x := clampf(r.get_center().x - bs.x / 2.0, 20.0, vp.x - bs.x - 20.0)
	var insets := UiKit.safe_insets()
	var bottom := vp.y - insets.y - 12.0
	var y := r.end.y + 18.0
	if y + bs.y > bottom:
		y = r.position.y - bs.y - 18.0
	y = clampf(y, insets.x + 12.0, maxf(insets.x + 12.0, bottom - bs.y))
	bubble.position = Vector2(x, y)
	bubble.modulate.a = 0.0
	create_tween().tween_property(bubble, "modulate:a", 1.0, 0.25)


func _place(d: ColorRect, rect: Rect2, alpha: float) -> void:
	d.position = rect.position
	d.size = Vector2(maxf(rect.size.x, 0.0), maxf(rect.size.y, 0.0))
	d.color.a = alpha


func finish() -> void:
	if _ring_tween:
		_ring_tween.kill()
	queue_free()
