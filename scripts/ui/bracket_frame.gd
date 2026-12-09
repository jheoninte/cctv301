class_name BracketFrame
extends Control
## Monitor frame drawn over the CCTV picture: a thin edge plus glowing
## L-shaped corner brackets. Ignores input.

@export var color := ConsoleStyle.CYAN
@export var arm := 34.0
@export var width := 4.0
@export var inset := 8.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(ConsoleStyle.EDGE, 0.9), false, 2.0)
	var i := inset
	var a := arm
	var corners := [
		[Vector2(i, i + a), Vector2(i, i), Vector2(i + a, i)],
		[Vector2(size.x - i - a, i), Vector2(size.x - i, i), Vector2(size.x - i, i + a)],
		[Vector2(size.x - i, size.y - i - a), Vector2(size.x - i, size.y - i), Vector2(size.x - i - a, size.y - i)],
		[Vector2(i + a, size.y - i), Vector2(i, size.y - i), Vector2(i, size.y - i - a)],
	]
	for pts in corners:
		var line := PackedVector2Array(pts)
		draw_polyline(line, Color(color, 0.25), width + 6.0, true)
		draw_polyline(line, color, width, true)
