shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;
#define RIG
#include "res://shaders/common.gdshaderinc"
#ifdef RIG
#include "res://shaders/rig.gdshaderinc"
#else
#include "res://shaders/bend.gdshaderinc"
#endif
// 寫實畫風平常沒有描邊；敵人快出招時才亮出一圈暗紅，保留原本的提示
uniform float flag = 0.0;
uniform float near_fade = 0.0;
void vertex() {
	vec3 o = vec3((fract(CUSTOM0.x) - 0.5) / 0.45, CUSTOM0.yz), n = NORMAL;
	if (flag < 0.02) { VERTEX = vec3(0.0, 0.0, 10.0); }
	else {
#ifdef RIG
	do_rig(VERTEX, n, o, CUSTOM0.x);
#else
	if (bend > 0.0) do_bend(VERTEX, n, o);
#endif
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = length(p);
	p += normalize(mat3(MODELVIEW_MATRIX) * o + vec3(0.0, 0.0, 1e-5)) * clamp(z * 0.0026, 0.007, 0.05) * flag;
	VERTEX = p * (1.0 + 0.12 / z);
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { ALBEDO = vec3(0.62, 0.035, 0.02); }
