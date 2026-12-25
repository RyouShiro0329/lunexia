shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/real/lit.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
uniform float speed = 1.0;
uniform vec3 tint = vec3(1.0);
void fragment() {
	float a = ns(vec3(UV.x * 26.0, UV.y * 5.0 - TIME * speed * 3.0, 1.0)), b = ns(vec3(UV.x * 70.0, UV.y * 11.0 - TIME * speed * 5.0, 4.0));
	float e = abs(UV.x * 2.0 - 1.0);
	float k = a * 0.6 + b * 0.4;
	ALBEDO = mix(vec3(0.30, 0.38, 0.42), vec3(0.95), smoothstep(0.35, 0.8, k + 0.2 * smoothstep(0.7, 1.0, UV.y))) * K;
	ALPHA = clamp(smoothstep(1.0, 0.55, e + (1.0 - k) * 0.35) * (0.35 + k * 0.8), 0.0, 1.0);
}
