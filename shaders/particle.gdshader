shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
global uniform float oil;
// 粒子：方格化的不規則塊狀，用網點代替半透明
varying vec4 v_col;
varying float v_seed;
void vertex() { v_col = COLOR; v_seed = float(INSTANCE_ID) * 7.31; }
void fragment() {
	vec2 q = mix((floor(UV * 7.0) + 0.5) / 7.0, UV, oil) * 2.0 - 1.0;
	float d = length(q) + (ns(vec3(q * 2.1, v_seed)) - 0.5) * 0.8;
	if (d > 0.95 || v_col.a < bayer(FRAGCOORD.xy)) discard;
	float l = -q.y * 0.5 + q.x * 0.35;
	ALBEDO = to_lin(v_col.rgb * mix(l > 0.25 ? 1.3 : (l < -0.25 ? 0.7 : 1.0), 1.0 + l * 0.6, oil));
}
