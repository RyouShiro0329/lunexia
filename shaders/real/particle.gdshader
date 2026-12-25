shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/real/lit.gdshaderinc"
// 粒子（寫實）：邊緣不規則的小碎屑，不用方格
varying vec4 v_col;
varying float v_seed;
void vertex() { v_col = COLOR; v_seed = float(INSTANCE_ID) * 7.31; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q) + (ns(vec3(q * 1.6, v_seed)) - 0.5) * 0.7;
	if (d > 0.80 || v_col.a * smoothstep(0.80, 0.35, d) < ign(FRAGCOORD.xy)) discard;
	ALBEDO = lin(v_col.rgb) * (0.85 - q.y * 0.25) * 0.6;
}
