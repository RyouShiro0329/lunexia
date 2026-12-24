shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 從地面炸起來的爆焰：一根根往回倒的尖刺，芯是白的、邊緣帶毛，後面一團火雲；火退了就轉成主色，最後剩塵煙
// UV.x 第幾根刺、UV.y 離地多高（1 是帶子頂端）；UV2.x 炸開幾秒、UV2.y 站多久；COLOR 退火之後的顏色、a 這一段長到幾成高
uniform sampler2D grain : filter_linear, repeat_enable;
float r1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float g(float x, float y) { return texture(grain, vec2(x, y)).r; }
void fragment() {
	float z = UV2.x, y = UV.y / max(COLOR.a, 0.05);
	if (z <= 0.0) discard;
	float up = 1.0 - pow(1.0 - min(z / 0.10, 1.0), 3.0);
	float x = UV.x + y * 0.62;             // 尖端往來的方向倒
	float jag = g(x * 0.16, y * 0.035 - z * 0.05) - 0.5;
	float puff = g(UV.x * 0.035, y * 0.05 - z * 0.04) * 0.6 + g(UV.x * 0.09, y * 0.12 - z * 0.09) * 0.4;
	float h = 0.20 + 0.14 * puff;
	for (int i = -1; i <= 1; i++) {
		float c = floor(x) + float(i);
		float o = x - c - 0.5 - (r1(c) - 0.5) * 0.5, w = 0.42 + 0.30 * r1(c + 7.0), tall = 0.42 + 0.56 * r1(c + 3.0);
		h = max(h, tall * pow(max(1.0 - abs(o) / w, 0.0), 1.7));
		h = max(h, tall * 0.62 * pow(max(1.0 - abs(o - 0.24) / (w * 0.42), 0.0), 1.4));      // 大刺旁邊再岔一根小的
	}
	float f = (h + jag * 0.22 * smoothstep(0.02, 0.3, h)) * up - y;
	float old = clamp((z - UV2.y) / 0.32, 0.0, 1.0);
	float fire = 1.0 - smoothstep(0.10, 0.34, z);
	float a = smoothstep(-0.015, 0.035, f) * smoothstep(old * 1.25 - 0.25, old * 1.25, puff);
	vec3 c = mix(COLOR.rgb, vec3(1.0, 0.86, 0.48), 1.0 - smoothstep(0.16, max(UV2.y, 0.17), z));
	c = mix(c, vec3(1.0), smoothstep(0.02, 0.13, f) * (1.0 - 0.45 * old));
	float glow = exp(-max(-f, 0.0) * 7.0) * fire * smoothstep(0.0, 0.05, z) * smoothstep(0.20, 0.62, puff) * (1.0 - smoothstep(0.75, 1.0, UV.y));
	float dust = smoothstep(0.30, 0.75, puff) * (1.0 - smoothstep(0.05, 0.34, y)) * smoothstep(0.06, 0.2, z) * (1.0 - smoothstep(UV2.y + 0.10, UV2.y + 0.55, z)) * 0.42;
	ALBEDO = c * a + (1.0 - a) * (vec3(1.0, 0.46, 0.10) * glow * 0.95 + vec3(0.80, 0.72, 0.56) * dust);
	ALPHA = a + (1.0 - a) * max(dust, glow * 0.35);
}
