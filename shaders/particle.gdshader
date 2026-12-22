shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// 粒子：不規則的圓點，用網點代替半透明
varying vec4 v_col;
varying float v_seed;
void vertex() { v_col = COLOR; v_seed = float(INSTANCE_ID) * 7.31; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q) + (ns(vec3(q * 2.1, v_seed)) - 0.5) * 0.75;
	if (d > 0.95 || v_col.a < bayer(FRAGCOORD.xy)) discard;
	float l = -q.y * 0.5 + q.x * 0.35 + (ns(vec3(q * 3.0, v_seed + 5.0)) - 0.5) * 0.8;
	ALBEDO = to_lin(v_col.rgb * (l > 0.28 ? 1.3 : (l < -0.22 ? 0.7 : 1.0)));
}
