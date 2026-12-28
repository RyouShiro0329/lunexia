shader_type spatial;
render_mode specular_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/skin.gdshaderinc"
// 圖轉立體的人物，半透明的那一層（睫毛、毛尖）：貼圖加兩段明暗。亮面用貼圖原色，暗面乘上偏暖的紫，邊界收得很窄
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float hit = 0.0;
uniform float glow = 1.0;
uniform float near_fade = 0.0;
uniform float indoor = 0.0;
uniform vec3 amb = vec3(0.3);
uniform vec3 key = vec3(0.0);
uniform vec3 key_dir = vec3(0.0, 1.0, 0.0);
varying vec3 wp;
varying float skin_;
void vertex() {
	do_skin(VERTEX, NORMAL, CUSTOM1);
	skin_ = mod(CUSTOM1.w, 2.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (near_fade > 0.0 && PROJECTION_MATRIX[3][3] == 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * bayer(FRAGCOORD.xy))) discard;
	vec4 t = texture(atlas, UV) * COLOR;
	ALPHA = t.a;
	vec3 c = t.rgb;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 4.0);
	ALBEDO = c * 0.66;
	EMISSION = c * 0.06 + c * rim * vec3(0.25, 0.24, 0.30);
	float w = step(0.35, hit);
	ALBEDO = mix(ALBEDO, vec3(1.0), w);
	EMISSION += vec3(1.0, 0.95, 0.85) * w * 0.7;
	ROUGHNESS = 1.0;
	AIR(wp, 0.85)
}
void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float s = smoothstep(0.47, 0.56, d) * mix(0.35, 1.0, ATTENUATION);
	vec3 sh = mix(vec3(0.60, 0.56, 0.74), vec3(0.86, 0.62, 0.62), skin_);
	DIFFUSE_LIGHT += mix(sh * 0.62, vec3(1.0), s) * LIGHT_COLOR / PI * 0.80;
}
