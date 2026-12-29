#include "res://shaders/air.gdshaderinc"
#ifdef RIG
#include "res://shaders/rig.gdshaderinc"
#else
#include "res://shaders/bend.gdshaderinc"
#endif
// 外框：很細，顏色是該處顏色的深色版，不是黑線。
// 把背面沿平均法線往外推，再沿視線往後退一點，只留下剪影邊緣，不會在方塊縫隙裡露出來。
// 寬度跟著距離放大，在畫面上大約固定兩個像素
uniform float flag = 0.0;
uniform float near_fade = 0.0;
varying vec3 wp;
varying vec3 col;
void vertex() {
	vec3 o = vec3((fract(CUSTOM0.x) - 0.5) / 0.45, CUSTOM0.yz), n = NORMAL;
#ifdef RIG
	do_rig(VERTEX, n, o, CUSTOM0.x);
#else
	if (bend > 0.0) do_bend(VERTEX, n, o);
#endif
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = length(p);
	p += normalize(mat3(MODELVIEW_MATRIX) * o + vec3(0.0, 0.0, 1e-5)) * (top.w > 0.5 ? 0.034 : clamp(z * 0.0014, 0.005, 0.03)) * (1.0 + abs(flag) * 2.2);
	wp = (INV_VIEW_MATRIX * vec4(p, 1.0)).xyz;
	col = COLOR.a < 0.5 ? COLOR.rgb * 0.5 : COLOR.rgb * vec3(0.24, 0.22, 0.30) + vec3(0.012, 0.010, 0.022);
	VERTEX = p * (1.0 + 0.12 / z);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	if (near_fade > 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * bayer(FRAGCOORD.xy))) discard;
	vec4 f = air(wp, CAMERA_POSITION_WORLD);
	ALBEDO = mix(mix(col, flag < 0.0 ? vec3(0.95, 0.72, 0.26) : vec3(0.92, 0.16, 0.12), abs(flag)), f.rgb, f.a * 0.85);
}
