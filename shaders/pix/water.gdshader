shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/pix/air.gdshaderinc"
// 像素寫實畫風的水面：深藍綠，岸邊一圈細碎白沫。
// 兩層像素波紋交錯流動，靠岸處有泡沫（COLOR.r＝離岸程度 0 岸邊、1 中央）
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec2 flow = vec2(0.10, 0.02);
uniform vec3 tint = vec3(1.0);
uniform float cave = 0.0;
varying vec3 w_pos;
varying float mid;
void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = COLOR.r;
	VERTEX.y += 0.025 * sin(TIME * 1.7 + w_pos.x * 1.3) * cos(TIME * 1.3 + w_pos.z * 1.1);
}
void fragment() {
	vec2 p = floor(w_pos.xz * 20.0) / 20.0;
	float w = ns(vec3(p * 0.7, TIME * 0.4)) * 0.35;
	vec3 a = texture(tex, w_pos.xz / 3.2 + flow * TIME + w * 0.12).rgb;
	vec3 b = texture(tex, w_pos.xz / 4.6 - flow.yx * TIME * 0.7 + 0.37 - w * 0.1).rgb;
	float lum = dot(min(a, b), vec3(0.3, 0.59, 0.11));
	float foam = step(mid + (ns(vec3(p * 2.2, TIME * 0.8)) - 0.5) * 0.35, 0.12);
	vec3 c = mix(mix(vec3(0.085, 0.165, 0.245), vec3(0.200, 0.330, 0.430), smoothstep(0.30, 0.62, lum)), min(a, b) * 0.75 + max(a, b) * 0.35, cave);
	c = mix(c, vec3(0.42, 0.55, 0.66), step(0.80, lum) * (1.0 - cave) * 0.6);
	c = mix(c * tint, vec3(0.80, 0.88, 0.95) * mix(1.0, 0.6, cave), foam);
	ALBEDO = c * (1.0 - cave);
	EMISSION = c * cave * vec3(0.42, 0.78, 0.86);
	ALPHA = mix(0.86, 0.95, foam);
	AIR(w_pos, 1.0)
}
