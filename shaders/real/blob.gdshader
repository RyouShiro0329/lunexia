shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix;
// 腳下的接觸陰影（寫實）：邊緣柔化
uniform float power = 0.4;
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = power * 1.15 * smoothstep(1.0, 0.15, d);
}
