shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/ripple.gdshaderinc"
// 水面：深藍綠，岸邊一圈細碎白沫。
// 兩層像素波紋交錯流動，靠岸處有泡沫（COLOR.r＝離岸程度 0 岸邊、1 中央）
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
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
	if (oil > 0.5) {
		vec3 v = normalize(CAMERA_POSITION_WORLD - w_pos), n = ripple(noise_l, w_pos.xz, flow * TIME, 0.30);
		float edge = mid + (texture(noise_l, w_pos.xz / 3.1 - flow * TIME * 0.5).g - 0.5) * 0.5, foam = smoothstep(0.16, 0.02, edge) * 0.55;
		vec3 c = mix(vec3(0.200, 0.215, 0.160), vec3(0.075, 0.120, 0.125), smoothstep(0.10, 0.85, edge));      // 岸邊看得到河床，中間深
		c = mix(mirror(c, n, v), vec3(0.035, 0.160, 0.185) + n.x * 0.25 + pow(1.0 - v.y, 3.0) * 0.10, cave);
		c = mix(c * tint, vec3(0.74, 0.79, 0.80) * mix(1.0, 0.45, cave), foam);
		ALBEDO = vec3(0.0);
		EMISSION = c;
		ALPHA = mix(mix(0.62, 0.92, smoothstep(0.0, 0.6, edge)), 0.95, foam);
		AIR(w_pos, 1.0)
	} else {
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
}
