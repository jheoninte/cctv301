class_name ScreenBase
extends Control
## Base for full-screen pages. Emit navigate("investigation") etc.; main.gd swaps screens.

signal navigate(screen_name: String)


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
