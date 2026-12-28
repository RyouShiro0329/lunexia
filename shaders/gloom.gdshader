shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// 整個畫面蓋上一層近黑的暗幕，畫在場景之後、斬光之前，所以斬光特別亮
uniform float k = 0.0;
global uniform vec4 top;            // 斜俯視（w 是 1）人很小，壓得太暗會找不到自己
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	float r = length(SCREEN_UV - 0.5);
	ALBEDO = vec3(0.014, 0.016, 0.026);
	ALPHA = k * (0.72 + 0.5 * r) * (1.0 - 0.45 * top.w);
}
