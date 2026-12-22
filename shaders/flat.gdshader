shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// 粒子、刀光、血跡：不受光，用網點代替半透明
varying float v_a;
void vertex() { v_a = COLOR.a; }
void fragment() { if (v_a < bayer(FRAGCOORD.xy)) discard; ALBEDO = to_lin(COLOR.rgb); }
