shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, blend_mix;
// 地面預警圈與震波。u＝進度；mode 0 預警（外圈＋由內往外填滿）、1 震波（往外擴的環）
uniform float u = 0.0;
uniform int mode = 0;
uniform vec3 col = vec3(0.95, 0.25, 0.16);
void fragment() {
	vec2 q = (floor(UV * 48.0) + 0.5) / 48.0 * 2.0 - 1.0;
	float d = length(q);
	if (d > 1.0) discard;
	if (mode == 0) {
		float a = d > 0.90 ? 0.95 : (d < u ? 0.50 : 0.18);
		ALBEDO = col; ALPHA = a;
	} else if (mode == 2) {      // 次元斬的範圍：往外長的細圈、內圈與放射狀刻痕
		vec2 p = UV * 2.0 - 1.0; float r = length(p), an = atan(p.y, p.x);
		if (r > u + 0.012) discard;
		float l = smoothstep(0.012, 0.0, abs(r - u + 0.004)) + 0.6 * smoothstep(0.008, 0.0, abs(r - u * 0.62)) + 0.35 * smoothstep(0.006, 0.0, abs(r - u * 0.3));
		l += 0.5 * step(0.985, cos(an * 24.0 + r * 5.0)) * step(u * 0.62, r) * step(r, u * 0.80);
		ALBEDO = mix(col, vec3(1.0), l * 0.5); ALPHA = clamp(l * 0.9 + 0.10 * r / max(u, 0.01), 0.0, 1.0);
	} else {
		float w = abs(d - u), k = 0.10 + 0.05 * (1.0 - u);
		if (w > k) discard;
		ALBEDO = mix(col, vec3(1.0), step(w, k * 0.4)); ALPHA = (1.0 - u) * 1.1;
	}
}
