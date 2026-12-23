shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// 劍氣、軌跡、月亮：不受光、畫在暗幕之後，用網點淡出（和刀光同一種畫法）
varying float v_a;
void vertex() { v_a = COLOR.a; }
void fragment() { if (v_a < bayer(FRAGCOORD.xy)) discard; ALBEDO = to_lin(COLOR.rgb); ALPHA = 1.0; }
