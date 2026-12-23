shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "common.gdshaderinc"
#include "rig.gdshaderinc"
// 閃避瞬間留下的殘影
uniform vec3 col : source_color = vec3(0.55, 0.75, 1.0);
uniform float k = 0.0;
void vertex() { vec3 o = vec3(0.0); do_rig(VERTEX, NORMAL, o, CUSTOM0.x); }
void fragment() {
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 1.2);
	if ((1.0 - k) * (0.35 + 0.65 * rim) < bayer(FRAGCOORD.xy)) discard;
	ALBEDO = mix(col, vec3(1.0), rim * 0.5);
}
