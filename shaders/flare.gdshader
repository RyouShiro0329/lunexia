shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 刀光、火花、閃光、火焰、震波、焦痕畫在同一個網格。UV2.y 的整數是種類、小數是亂數種子；UV2.x 是走到幾成
#include "moonlight.gdshaderinc"
uniform sampler2D grain : filter_linear, repeat_enable;
float g(vec2 p) { return texture(grain, p).r; }
vec3 heat(float h) {      // 煙 → 暗紅 → 橘 → 黃 → 白
	vec3 c = mix(vec3(0.13, 0.11, 0.11), vec3(0.62, 0.10, 0.02), smoothstep(0.05, 0.28, h));
	c = mix(c, vec3(1.0, 0.42, 0.06), smoothstep(0.24, 0.48, h));
	c = mix(c, vec3(1.0, 0.80, 0.32), smoothstep(0.46, 0.72, h));
	return mix(c, vec3(1.0, 0.98, 0.88), smoothstep(0.70, 0.98, h));
}
void fragment() {
	int k = int(floor(UV2.y));
	float sd = fract(UV2.y), t = UV2.x;
	vec2 q = UV * 2.0 - 1.0;
	vec3 c = COLOR.rgb;
	float a = 0.0, solid = 0.0;
	vec3 cool = c.b > c.r ? vec3(0.94, 0.98, 1.0) : vec3(1.0, 0.97, 0.92);      // 最亮處：冷色偏冷白、暖色偏暖白
	if (k == 0) {             // 刀光：UV.x 沿著刀勢幾公尺、UV.y 刀根 0 到刀尖 1
		float n = g(vec2(UV.x * 0.020, UV.y * 0.30)) * 0.55 + g(vec2(UV.x * 0.035 + 0.4, UV.y * 0.85)) * 0.45;
		float body = pow(UV.y, 1.35) * (0.42 + 0.95 * n) * (1.0 - smoothstep(0.93, 1.0, UV.y));
		float rim = smoothstep(0.80, 0.93, UV.y) * (1.0 - smoothstep(0.94, 1.0, UV.y));
		float d = body * 0.85 + rim * 0.75 * (1.0 - t) - t * t * (0.55 + 0.9 * (1.0 - n));
		a = smoothstep(0.02, 0.42, d) * COLOR.a;
		c = mix(c * c, c, smoothstep(0.05, 0.35, d));
		c = mix(c, cool, smoothstep(0.40, 0.85, d));
		if (moonlit(COLOR.rgb)) c = moonlight(UV.y, d, COLOR.b);
		solid = 0.80;
	} else if (k == 1) {      // 火花：頭亮尾細
		float w = 1.0 - abs(q.y) / max(0.08, UV.x);
		a = clamp(w, 0.0, 1.0) * smoothstep(0.0, 0.5, UV.x) * COLOR.a;
		c = mix(c, c.b > c.r ? cool : vec3(1.0, 0.97, 0.86), smoothstep(0.35, 0.9, w * UV.x) * (1.0 - t));
		solid = 0.35;
	} else if (k == 2) {      // 柔光
		float r = max(0.0, 1.0 - length(q));
		a = r * r * COLOR.a;
	} else if (k == 3) {      // 命中的閃光：中心亮，幾道長短不一的光芒
		float r = length(q), an = atan(q.y, q.x) + sd * 6.28;
		float ray = pow(abs(cos(an * 2.0)), 40.0) + 0.75 * pow(abs(cos(an * 1.5 + 1.1)), 60.0) + 0.5 * pow(abs(cos(an * 3.5 + 2.0)), 50.0);
		float d = 0.13 / (r + 0.10) - 0.12 + ray * pow(max(0.0, 1.0 - r), 2.0) * 0.9;
		a = clamp(d, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, r)) * pow(1.0 - t, 1.4) * COLOR.a;
		c = mix(c, cool, smoothstep(0.25, 0.7, a));
		solid = 0.4;
	} else if (k == 4) {      // 火團：從裡面開始燒空，變成煙散掉
		vec2 o = vec2(sd * 7.0, sd * 3.0);
		float n = g(q * 0.045 + o + vec2(0.0, t * 0.05)) * 0.62 + g(q * 0.11 + o * 1.7 + vec2(0.0, t * 0.10)) * 0.38;
		float d = 1.0 - length(q) + (n - 0.5) * 1.15 - t * t * 0.80;
		a = smoothstep(0.02, 0.30, d) * (1.0 - smoothstep(0.80, 1.0, length(q)));
		float h = clamp(d * 1.05 + 0.30 - t * 1.55 + (n - 0.5) * 0.7, 0.0, 1.0) * COLOR.r;
		c = heat(h);
		a *= COLOR.a * mix(0.80 * (1.0 - t), 1.0, smoothstep(0.08, 0.35, h));
		solid = mix(0.95, 0.55, smoothstep(0.25, 0.7, h));
	} else if (k == 5) {      // 震波：UV.x 繞一圈、UV.y 由內往外
		float n = g(vec2(UV.x * 0.9, UV.y * 0.05 + t * 0.06));
		float d = pow(UV.y, 2.0) * (1.0 - smoothstep(0.86, 1.0, UV.y)) * (0.45 + 1.1 * n) - t * (0.25 + 0.8 * (1.0 - n));
		a = smoothstep(0.02, 0.45, d) * COLOR.a;
		c = mix(c, c.b > c.r ? vec3(0.95, 0.99, 1.0) : vec3(1.0, 0.95, 0.80), smoothstep(0.35, 0.75, d));
		solid = 0.4;
	} else if (k == 6) {      // 切口：細長的一道白光，兩頭尖
		float w = pow(max(0.0, 1.0 - abs(q.x)), 0.7) * (1.0 - t);
		float d = 1.0 - abs(q.y) / max(0.01, w);
		a = smoothstep(0.0, 0.55, d) * COLOR.a * step(0.0, d);
		c = mix(c, cool, smoothstep(0.25, 0.6, d));
		solid = 0.7;
	} else if (k == 8) {      // 月牙：UV.x 沿著刃、UV.y 內緣 0 到外緣 1，t 是離尖端多遠；COLOR.a 變小時一絲一絲散掉
		float w = g(vec2(UV.x * 0.020, UV.y * 0.16));
		float n = w * 0.55 + g(vec2(UV.x * 0.034 + 0.37, UV.y * 0.55 + 0.2)) * 0.45;
		float tip = pow(clamp(t * (0.6 + 0.9 * w), 0.0, 1.0), 0.6);
		float body = pow(UV.y, 1.5) * (0.30 + 1.05 * n);
		float rim = smoothstep(0.78, 0.92, UV.y);
		float d = (body * 0.80 + rim * 0.55) * tip * (1.0 - smoothstep(0.965, 1.0, UV.y)) - (1.0 - COLOR.a) * (0.30 + 1.1 * (1.0 - n));
		a = smoothstep(0.03, 0.46, d);
		c = mix(c * c * vec3(0.55, 0.75, 1.0), c, smoothstep(0.06, 0.42, d));
		c = mix(c, vec3(0.97, 0.99, 1.0), smoothstep(0.52, 0.98, d));
		if (moonlit(COLOR.rgb)) c = moonlight(UV.y, d, COLOR.b);
		solid = 0.88;
	} else if (k == 9) {      // 月牙後面拖的風：UV.x 橫向、UV.y 從刃邊 0 往後到 1
		float n = g(vec2(UV.x * 0.16, UV.y * 0.035 - TIME * 0.35)) * 0.6 + g(vec2(UV.x * 0.42 + 0.3, UV.y * 0.05 - TIME * 0.5)) * 0.4;
		float d = (1.0 - UV.y) * smoothstep(0.36, 0.74, n) * min(1.0, t * 1.6);
		a = d * COLOR.a;
		c = mix(c, vec3(1.0), smoothstep(0.45, 0.95, d) * 0.7);
		solid = 0.35;
	} else if (k == 10) {     // 滿月：球面明暗、月海、隕石坑、外圈月暈
		vec2 p = q / 0.64;
		float far = length(p);
		vec2 m = (floor(p * 46.0) + 0.5) / 46.0;      // 月面用小方格，和場景的像素貼圖一致
		float bend = 1.0 + 0.45 * dot(m, m);
		vec2 s = m * bend;
		float sea = smoothstep(0.44, 0.62, g(s * 0.035 + vec2(0.13, 0.42)) * 0.65 + g(s * 0.085 + 0.2) * 0.35);
		float lum = 0.93 - 0.30 * sea + (g(s * 0.33) - 0.5) * 0.10;
		for (int i = 0; i < 9; i++) {
			float f = float(i);
			vec2 o = vec2(fract(sin(f * 12.98 + 1.0) * 437.5), fract(sin(f * 78.23 + 2.0) * 943.1)) * 1.7 - 0.85;
			float z = 0.07 + 0.13 * fract(f * 0.618), e = length(s - o) / z;
			float lit = dot((s - o) / z, vec2(-0.6, -0.8));      // 坑緣一邊亮、一邊暗
			lum += 0.13 * lit * (1.0 - smoothstep(0.0, 0.40, abs(e - 0.9))) - 0.07 * (1.0 - smoothstep(0.5, 1.0, e));
		}
		lum *= 0.72 + 0.28 * sqrt(max(0.0, 1.0 - dot(m, m)));
		float disc = 1.0 - smoothstep(0.985, 1.01, far);
		float halo = (exp(-max(far - 1.0, 0.0) * 5.0) * 0.55 + exp(-max(far - 1.0, 0.0) * 1.9) * 0.22) * (1.0 - smoothstep(1.15, 1.55, far));
		vec3 body = mix(vec3(0.36, 0.48, 0.74), vec3(0.96, 0.98, 1.0), clamp(lum, 0.0, 1.0));
		ALBEDO = (body * disc + c * halo * (1.0 - disc)) * COLOR.a;
		ALPHA = disc * COLOR.a;
	} else if (k == 11) {     // 打中的星芒：實心，邊緣一根一根長短不齊的刺，愈來愈小
		float an = atan(q.y, q.x) + sd * 6.28, r = length(q);
		float edge = 0.26 + 0.42 * pow(abs(cos(an * 2.5)), 5.0) + 0.30 * pow(abs(cos(an * 4.0 + sd * 9.0)), 9.0);
		a = step(r, edge * (1.0 - t * 0.45)) * COLOR.a;
		solid = 1.0;
	} else {                  // 焦痕：黑，裂縫裡還有餘燼
		vec2 o = vec2(sd * 5.0, sd * 2.0);
		float n = g(q * 0.05 + o) * 0.6 + g(q * 0.13 + o) * 0.4;
		float d = 1.0 - length(q) + (n - 0.5) * 0.9;
		a = smoothstep(0.05, 0.5, d) * (1.0 - smoothstep(0.55, 1.0, t)) * 0.72;
		float vein = (1.0 - smoothstep(0.0, 0.07, abs(n - 0.5))) * smoothstep(0.15, 0.6, d) * (1.0 - smoothstep(0.05, 0.6, t));
		ALBEDO = vec3(0.05, 0.035, 0.03) * a + vec3(1.0, 0.38, 0.06) * vein;
		ALPHA = a;
	}
	if (k < 7 || k == 8 || k == 9 || k == 11) { ALBEDO = c * a; ALPHA = a * solid; }
}
