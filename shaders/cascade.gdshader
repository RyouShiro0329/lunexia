shader_type spatial;
render_mode specular_disabled, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/strands.gdshaderinc"
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
// 大瀑布：一整片水簾，上面往外彎、下面散開。UV 是公尺（橫、從頂端往下）
uniform float wide = 5.0;      // 一半多寬
uniform float tall = 34.0;
uniform float layer = 0.0;     // 0 是主水簾，1 是前面零散的水花
varying vec3 w_pos;
void vertex() { w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float down = UV.y / tall;
	if (oil > 0.5) {
		float w = strands(noise_l, vec2(UV.x * mix(1.0, 0.8, down) + layer * 13.0, UV.y * mix(1.0, 0.72, down)), TIME * (1.3 + layer * 0.3)), e = wide * (0.62 + 0.58 * w) - abs(UV.x);
		if (e < 0.0 || w < mix(0.34, 0.50, layer)) discard;
		ALBEDO = torrent(w + down * 0.10 - 0.12 * smoothstep(1.4, 0.0, e)) * 0.80;
	} else {
	vec2 q = floor(UV * 9.0) / 9.0;
	float run = TIME * (7.0 + layer * 2.0) - q.y * mix(1.0, 0.55, q.y / tall);
	float a = ns(vec3(q.x * 1.5 + layer * 9.0, run * 0.34, 1.0)), b = ns(vec3(q.x * 4.2, run * 0.9, 7.0 + layer)), c = ns(vec3(q.x * 0.55, run * 0.10, 3.0));
	float edge = wide * (0.74 + 0.30 * c + 0.10 * b) - abs(q.x);
	float w = a * 0.62 + b * 0.38;
	if (edge < 0.0 || (layer > 0.5 && w < 0.56)) discard;
	float k = smoothstep(0.26, 0.74, w + q.y / tall * 0.16 - smoothstep(1.0, 0.0, edge) * 0.10);
	ALBEDO = mix(vec3(0.17, 0.27, 0.34), vec3(0.62, 0.68, 0.72), floor(k * 4.0 + 0.5) / 4.0);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.8, -0.6, 0.0)).xyz);
	AIR(w_pos, 1.0)
}
