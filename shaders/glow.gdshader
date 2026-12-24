shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// 劍氣、軌跡、月亮：不受光、畫在暗幕之後，用網點淡出（和刀光同一種畫法）
// 擋在鏡頭和玩家中間的部分變淡，大招才不會把整個畫面蓋住
global uniform vec3 player_pos;
uniform float veil = 0.16;         // 擋在玩家前面的部分留幾成
varying float v_a;
void vertex() {
	float me = -(VIEW_MATRIX * vec4(player_pos + vec3(0.0, 1.1, 0.0), 1.0)).z;
	float at = -(VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	v_a = COLOR.a * mix(veil, 1.0, smoothstep(0.45, 0.94, at / max(me, 0.5)));
}
void fragment() { if (v_a < bayer(FRAGCOORD.xy)) discard; ALBEDO = to_lin(COLOR.rgb); ALPHA = 1.0; }
