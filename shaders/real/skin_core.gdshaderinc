#include "res://shaders/common.gdshaderinc"
#ifdef RIG
uniform vec4 bones[66];
#else
#include "res://shaders/bend.gdshaderinc"
#endif
#include "res://shaders/real/lit.gdshaderinc"
// 寫實角色：一張圖集（底色＋透空）與一張法線圖（rg 法線、b 粗糙、a 金屬）。每個頂點最多跟兩根骨頭
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D nor : filter_linear_mipmap, repeat_disable;
uniform float hit = 0.0;
uniform float glow = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float near_fade = 0.0;
uniform float indoor = 0.0;
uniform vec3 amb = vec3(0.3);
uniform vec3 key = vec3(0.0);
uniform vec3 key_dir = vec3(0.0, 1.0, 0.0);
uniform float fur = 0.0;
varying vec3 wp;
varying float eye;
void vertex() {
#ifdef RIG
	int a = int(CUSTOM0.x + 0.5) * 3, b = int(CUSTOM0.y + 0.5) * 3;
	float w = CUSTOM0.z;
	vec4 r0 = mix(bones[a], bones[b], w), r1 = mix(bones[a + 1], bones[b + 1], w), r2 = mix(bones[a + 2], bones[b + 2], w), p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(r0, p), dot(r1, p), dot(r2, p));
	NORMAL = vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL));
#else
	vec3 o = vec3(0.0);
	if (bend > 0.0) do_bend(VERTEX, NORMAL, o);
#endif
	if (PROJECTION_MATRIX[3][3] != 0.0) VERTEX -= NORMAL * 0.028;      // 影子用的往內縮，才不會在自己身上投出雜點
	eye = 1.0 - COLOR.a;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 t = texture(atlas, UV);
	if (t.a < 0.42) discard;
	if (near_fade > 0.0 && PROJECTION_MATRIX[3][3] == 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * ign(FRAGCOORD.xy))) discard;
	vec4 m = texture(nor, UV);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	n = bump(n, VERTEX, UV, m.xy * 2.0 - 1.0, 1.0);
	NORMAL = n;
	vec3 c = lin(t.rgb) * COLOR.rgb * tint;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float white = step(0.35, hit);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	vec3 env = hemi(r.y * 1.5) * (1.0 - m.b * 0.6);      // 金屬映出天光
	vec3 day = c * hemi(wn.y) * (1.0 - m.a * 0.75) + mix(vec3(0.04), c, m.a) * env * (0.35 + 1.1 * m.a) + rim * SKY_UP * 0.07 * (1.0 - m.b * 0.5);
	vec3 cave = c * (lin(amb) * (0.72 + 0.28 * wn.y) + lin(key) * clamp(dot(wn, key_dir) * 0.6 + 0.4, 0.0, 1.0)) * 1.6 + rim * lin(amb) * 0.4;
	float iris = eye * eye * smoothstep(0.05, 0.35, max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)));      // 頂點標成會發光、貼圖又有顏色的地方：魔眼、結晶
	ALBEDO = mix(c, vec3(1.0), white) * (1.0 - indoor) * K;
	EMISSION = (mix(day, cave, indoor) * (1.0 - white) + vec3(1.0, 0.95, 0.85) * white * 0.8 + lin(t.rgb) * 2.8 * iris * glow) * K;
	METALLIC = m.a * 0.6;
	ROUGHNESS = clamp(m.b, 0.08, 1.0);
	SPECULAR = mix(0.30, 0.05, m.b);
	FOG = haze(wp, CAMERA_POSITION_WORLD);
}
