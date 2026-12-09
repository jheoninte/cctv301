class_name Crt
extends RefCounted
## CRT monitor overlays: scanlines + vignette, and TV static.

const STATIC_SHADER := """
shader_type canvas_item;
uniform float amount = 0.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 cell = floor(UV * vec2(180.0, 101.0));
	float n = rnd(cell + vec2(floor(TIME * 30.0) * 7.0, floor(TIME * 30.0) * 3.0));
	float band = step(0.92, rnd(vec2(floor(UV.y * 40.0), floor(TIME * 12.0))));
	COLOR = vec4(vec3(n * 0.9 + band * 0.3), amount);
}
"""

const SCANLINE_SHADER := """
shader_type canvas_item;
void fragment() {
	float line = step(0.5, fract(UV.y * 202.0));
	vec2 d = UV - vec2(0.5);
	float vig = smoothstep(0.35, 0.75, length(d * vec2(1.0, 1.3)));
	COLOR = vec4(0.0, 0.0, 0.0, line * 0.16 + vig * 0.55);
}
"""


static func _rect(code: String) -> ColorRect:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	var r := ColorRect.new()
	r.material = m
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func scanlines() -> ColorRect:
	return _rect(SCANLINE_SHADER)


## Static overlay; drive it with burst() or set_shader_parameter("amount", 0..1).
static func static_noise() -> ColorRect:
	return _rect(STATIC_SHADER)


## Flash of static that fades out. Plays the static sound.
static func burst(noise: ColorRect, strength: float = 0.9, dur: float = 0.5) -> void:
	Sfx.play("static")
	var m := noise.material as ShaderMaterial
	m.set_shader_parameter("amount", strength)
	noise.create_tween().tween_method(
		func(v: float): m.set_shader_parameter("amount", v), strength, 0.0, dur)
