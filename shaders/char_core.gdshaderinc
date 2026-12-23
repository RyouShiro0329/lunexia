#include "common.gdshaderinc"
#ifdef RIG
#include "rig.gdshaderinc"
#else
#include "bend.gdshaderinc"
#endif
// 方塊角色：頂點色。COLOR.a = 0 的方塊會自己發光（魔眼、魔礦結晶）
uniform float hit = 0.0;
uniform float glow = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float near_fade = 0.0;          // 同伴與敵人貼近鏡頭時用網點變透明，不擋住主角
uniform float indoor = 0.0;             // 1＝在礦坑裡，改用下面三個值打光
uniform vec3 amb = vec3(0.3);
uniform vec3 key = vec3(0.0);
uniform vec3 key_dir = vec3(0.0, 1.0, 0.0);
varying vec3 wn;
void vertex() {
	vec3 o = vec3(0.0);
#ifdef RIG
	do_rig(VERTEX, NORMAL, o, CUSTOM0.x);
#else
	if (bend > 0.0) do_bend(VERTEX, NORMAL, o);
#endif
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	if (near_fade > 0.0 && PROJECTION_MATRIX[3][3] == 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * bayer(FRAGCOORD.xy))) discard;
	vec3 c = COLOR.rgb * tint;
	float g = step(COLOR.a, 0.5);
	ROUGHNESS = 0.7;
	float w = step(0.35, hit);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	vec3 lit = c * (amb * (0.72 + 0.28 * wn.y) + key * clamp(dot(normalize(wn), key_dir) * 0.6 + 0.4, 0.0, 1.0));
	ALBEDO = mix(c * (1.0 - g), vec3(1.0), w) * (1.0 - indoor);
	EMISSION = c * g * glow * 1.1 + c * rim * vec3(0.25, 0.35, 0.5) * (1.0 - indoor) + rim * (amb * 0.35 + key * 0.45) * indoor * (1.0 - g) + c * (1.0 - g) * 0.05 + lit * (1.0 - g) * indoor * (1.0 - w) + vec3(1.0, 0.95, 0.85) * w * (0.7 + 0.3 * indoor);
}
