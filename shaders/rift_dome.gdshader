shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 次元斬籠罩的範圍：邊緣發亮的球殼，表面有細細的裂線
uniform float k = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec3 n = normalize(lp);
	float g = abs(fract(n.y * 7.0 + 0.6 * sin(n.x * 5.0 + n.z * 4.0)) - 0.5);
	float ln = smoothstep(0.03, 0.0, g) * 0.35;
	ALBEDO = vec3(0.46, 0.49, 0.55) * (rim * 1.1 + ln * (rim * 2.0 + 0.10)) * k;
}
