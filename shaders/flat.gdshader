shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "common.gdshaderinc"
// 刀光、子彈：不受光
varying float v_a;
void vertex() { v_a = COLOR.a; }
void fragment() { if (v_a < bayer(FRAGCOORD.xy)) discard; ALBEDO = to_lin(COLOR.rgb); }
