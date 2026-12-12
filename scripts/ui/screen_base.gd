class_name ScreenBase
extends Control
## Base for full-screen pages. Emit navigate("investigation") etc.; main.gd swaps screens.

signal navigate(screen_name: String)

const TOAST_FADE_SECONDS := 0.22

var previous_screen := ""
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: Tween


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _show_toast(message: String, color: Color = UiKit.HINT) -> void:
	if not is_inside_tree() or message.is_empty():
		return
	if not is_instance_valid(_toast_panel):
		_toast_panel = PanelContainer.new()
		_toast_panel.name = "FeedbackToast"
		_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_panel.z_index = 100
		_toast_label = UiKit.label("", 26)
		_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_panel.add_child(_toast_label)
		add_child(_toast_panel)
		_toast_panel.anchor_left = 0.10
		_toast_panel.anchor_right = 0.90
		_toast_panel.anchor_top = 0.58
		_toast_panel.anchor_bottom = 0.58
		_toast_panel.offset_left = 0
		_toast_panel.offset_right = 0
		_toast_panel.offset_top = 0
		_toast_panel.offset_bottom = 0
	if _toast_timer and _toast_timer.is_valid():
		_toast_timer.kill()
	_toast_panel.add_theme_stylebox_override("panel",
		ConsoleStyle.panel(color, 0.0, Color("#111d26"), 10, 16))
	_toast_label.text = L10n.keep_tail(message)
	_toast_panel.modulate.a = 1.0
	_toast_panel.show()
	_toast_timer = create_tween()
	_toast_timer.tween_interval(clampf(2.3 + message.length() * 0.028, 2.6, 4.5))
	if TOAST_FADE_SECONDS > 0.0:
		_toast_timer.tween_property(_toast_panel, "modulate:a", 0.0, TOAST_FADE_SECONDS)
	_toast_timer.tween_callback(_toast_panel.hide)


func _dismiss_toast() -> void:
	if _toast_timer and _toast_timer.is_valid():
		_toast_timer.kill()
	if is_instance_valid(_toast_panel):
		_toast_panel.hide()
