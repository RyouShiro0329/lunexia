#include "common.gdshaderinc"
#ifdef RIG
#include "rig.gdshaderinc"
#else
#include "bend.gdshaderinc"
#endif
// 角色外框：把背面沿平均法線往外推，再沿視線往後退一點，只留下剪影邊緣，不會在方塊縫隙裡露出來。
// 寬度跟著距離放大，在畫面上大約固定兩個像素
uniform float flag = 0.0;
uniform float near_fade = 0.0;
void vertex() {
	vec3 o = vec3((fract(CUSTOM0.x) - 0.5) / 0.45, CUSTOM0.yz), n = NORMAL;
#ifdef RIG
	do_rig(VERTEX, n, o, CUSTOM0.x);
#else
	if (bend > 0.0) do_bend(VERTEX, n, o);
#endif
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = length(p);
	p += normalize(mat3(MODELVIEW_MATRIX) * o + vec3(0.0, 0.0, 1e-5)) * clamp(z * 0.0030, 0.008, 0.06) * (1.0 + flag * 0.8);
	VERTEX = p * (1.0 + 0.12 / z);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	if (near_fade > 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * bayer(FRAGCOORD.xy))) discard;
	ALBEDO = mix(vec3(0.075, 0.07, 0.11), vec3(0.92, 0.16, 0.12), flag);
}
