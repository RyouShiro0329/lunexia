shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "common.gdshaderinc"
#include "rig.gdshaderinc"
// 魔眼看到的因果殘影：紅色網點剪影，越久以後的越淡
uniform float k = 0.5;
void vertex() { vec3 o = vec3(0.0); do_rig(VERTEX, NORMAL, o, CUSTOM0.x); }
void fragment() {
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 1.5);
	float a = mix(0.62, 0.22, k) + rim * 0.35 + 0.10 * sin(TIME * 9.0 - k * 6.0);
	if (a < bayer(FRAGCOORD.xy)) discard;
	ALBEDO = mix(vec3(0.95, 0.16, 0.13), vec3(1.0, 0.72, 0.45), rim);
}
