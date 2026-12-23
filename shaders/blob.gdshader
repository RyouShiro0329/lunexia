shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix;
// 腳下的圓形影子，像素化邊緣
uniform float power = 0.4;
void fragment() {
	vec2 q = (floor(UV * 16.0) + 0.5) / 16.0 * 2.0 - 1.0;
	float d = length(q);
	ALBEDO = vec3(0.02, 0.03, 0.06);
	ALPHA = d > 0.98 ? 0.0 : power * (d > 0.72 ? 0.5 : 1.0);
}
