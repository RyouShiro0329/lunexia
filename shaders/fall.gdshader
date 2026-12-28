shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/strands.gdshaderinc"
// 瀑布水簾
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
global uniform float oil;
uniform float speed = 1.0;
uniform vec3 tint = vec3(1.0);
void fragment() {
	if (oil > 0.5) {
		float side = abs(UV.x * 2.0 - 1.0), w = strands(noise_l, vec2(UV.x * 4.0 + speed * 7.0, UV.y * 11.0), TIME * speed);
		if (side > 0.62 + 0.62 * w || w < 0.36) discard;
		ALBEDO = torrent(w + 0.10 * smoothstep(0.72, 1.0, UV.y)) * (1.0 - 0.22 * side * side) * mix(vec3(1.0), tint, 0.75);
	} else {
	vec2 uv = vec2(UV.x * 1.6, floor(UV.y * 160.0) / 64.0 - TIME * speed);
	vec4 t = texture(tex, uv);
	float e = abs(UV.x * 2.0 - 1.0);
	if (t.a < 0.5 || e > 0.86 + 0.14 * t.g) discard;
	ALBEDO = t.rgb * tint * (0.85 + 0.35 * smoothstep(0.8, 1.0, UV.y));
	}
}
