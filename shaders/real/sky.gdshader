shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/real/lit.gdshaderinc"
// 天空：實拍天空的上半球（Poly Haven，CC0），慢慢轉動；太陽的位置對齊遊戲裡的光
uniform sampler2D sky : filter_linear, repeat_enable;
varying vec3 d;
void vertex() { d = VERTEX; }
void fragment() {
	vec3 v = normalize(d);
	float az = atan(v.x, -v.z) / TAU;
	float e = clamp(asin(clamp(v.y, -1.0, 1.0)) / (0.5 * PI), 0.004, 0.996);
	vec3 s = textureLod(sky, vec2(az + 0.4075 + TIME * 0.00004, 1.0 - e), 0.0).rgb;
	vec3 c = s * s * 2.6;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.82);
	c = mix(vec3(0.58, 0.68, 0.80), c * vec3(1.15, 1.18, 1.16), smoothstep(-0.02, 0.26, v.y));
	ALBEDO = c * K;
}
