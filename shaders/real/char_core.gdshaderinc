#include "res://shaders/common.gdshaderinc"
#ifdef RIG
#include "res://shaders/rig.gdshaderinc"
#else
#include "res://shaders/bend.gdshaderinc"
#endif
#include "res://shaders/real/lit.gdshaderinc"
// 角色（寫實光影）。COLOR.a＝0 自己發光；其餘是金屬與光滑程度：a 大於 0.5，愈接近 0.5 愈亮滑
uniform float hit = 0.0;
uniform float glow = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float near_fade = 0.0;
uniform float indoor = 0.0;
uniform vec3 amb = vec3(0.3);
uniform vec3 key = vec3(0.0);
uniform vec3 key_dir = vec3(0.0, 1.0, 0.0);
varying vec3 wn;
varying float up;
varying vec3 wp;
void vertex() {
	vec3 o = vec3(0.0);
#ifdef RIG
	do_rig(VERTEX, NORMAL, o, CUSTOM0.x);
#else
	if (bend > 0.0) do_bend(VERTEX, NORMAL, o);
#endif
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	up = VERTEX.y;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (near_fade > 0.0 && PROJECTION_MATRIX[3][3] == 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * ign(FRAGCOORD.xy))) discard;
	vec3 s = COLOR.rgb * tint;
	s = mix(vec3(dot(s, vec3(0.3, 0.59, 0.11))), s, 0.86);
	vec3 c = lin(s);
	float g = step(COLOR.a, 0.5);
	float w = step(0.35, hit);
	vec3 n = normalize(wn);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0);
	vec3 lit = c * (lin(amb) * (0.72 + 0.28 * n.y) + lin(key) * clamp(dot(n, key_dir) * 0.6 + 0.4, 0.0, 1.0)) * 1.6;
	ALBEDO = mix(c * (1.0 - g), vec3(1.0), w) * (1.0 - indoor) * K;
	vec3 day = c * hemi(n.y) + rim * SKY_UP * 0.12;
	EMISSION = (c * g * glow * 1.6 + (day * (1.0 - indoor) + (lit + rim * lin(amb)) * indoor) * (1.0 - g) * (1.0 - w) + vec3(1.0, 0.95, 0.85) * w * 0.8) * K;
	FOG = haze(wp, CAMERA_POSITION_WORLD);
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
}
