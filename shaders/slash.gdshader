shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 斬擊甩過去的光。UV.x 沿著刀勢第幾弧度、UV.y 內緣 0 到外緣 1；UV2.x 散掉幾成、UV2.y 離兩端多遠（0 就是尖端）；COLOR 主色與濃淡
// style 對應 Reap.LOOKS：0 氣流、1 銳月、2 重鋼、3 月焰
uniform int style = 0;
uniform sampler2D grain : filter_linear, repeat_enable;
float g(float x, float y) { return texture(grain, vec2(x, y)).r; }

// 有刷痕的寬氣流：外緣燒白、往內轉成主色、再退成深色，散的時候一絲一絲斷開
vec4 flow(vec2 p, float old, float tip, vec3 col) {
	float wide = g(p.x * 0.012, p.y * 0.12);
	float n = wide * 0.6 + g(p.x * 0.026 + 0.37, p.y * 0.44 + 0.2) * 0.4;
	float k = pow(clamp(tip * (0.55 + 0.9 * wide), 0.0, 1.0), 0.6);      // 刷痕有長有短，尖端才會分岔
	float t = (p.y - 0.80) / max(k, 0.02) + 0.80;
	float d = pow(clamp(t / 0.86, 0.0, 1.0), 1.3) * (1.0 - smoothstep(0.86, 1.0, t)) * (0.34 + 1.06 * n);
	d -= old * (0.35 + 1.3 * (1.0 - n));
	float a = smoothstep(0.02, 0.52, d);
	vec3 c = mix(col * col, col, smoothstep(0.06, 0.50, d));
	return vec4(mix(c, vec3(1.0), smoothstep(0.50, 0.92, d)), a);
}

// 動畫分色：一輪乾淨的月牙，顏色分成三階、邊界俐落，散的時候從內緣往外削成一條線
vec4 cel(vec2 p, float old, float tip, vec3 col) {
	float k = pow(clamp(tip, 0.0, 1.0), 0.55) * (1.0 - 0.9 * old);
	float t = (p.y - 0.97) / max(k, 0.01) + 0.97;
	float w = fwidth(t) * 0.8 + 0.004;
	float cut = smoothstep(0.70, 0.70 + 0.05, g(p.x * 0.007 + 0.1, p.y * 0.30)) * (1.0 - smoothstep(0.62, 0.70, t));      // 順著刀勢的幾道缺口
	float a = smoothstep(0.0, w, t) * (1.0 - smoothstep(0.97 - w, 0.97, t)) * (1.0 - cut);
	vec3 c = mix(vec3(0.10, 0.20, 0.62), col, smoothstep(0.16, 0.16 + w, t));
	c = mix(c, vec3(0.72, 0.94, 1.0), smoothstep(0.46, 0.46 + w, t));
	return vec4(mix(c, vec3(1.0), smoothstep(0.68, 0.68 + w, t)), a);
}

// 真的刀光：刃口走過的一條白線，後面只有鋼鐵反光拖出來的殘影
vec4 steel(vec2 p, float old, float tip, vec3 col) {
	float k = smoothstep(0.0, 0.45, tip) * (1.0 - old);
	float fine = g(p.x * 0.004, p.y * 0.80) * 0.6 + g(p.x * 0.010 + 0.6, p.y * 1.90) * 0.4;
	float edge = exp(-pow((p.y - 0.955) / (0.012 + 0.030 * k), 2.0));
	float smear = smoothstep(0.34, 0.80, fine) * p.y * p.y * (1.0 - smoothstep(0.95, 0.98, p.y));
	float veil = p.y * p.y * 0.42 * (1.0 - smoothstep(0.95, 0.98, p.y));
	float a = clamp(edge * k * 1.3 + (smear * 0.95 + veil) * k, 0.0, 1.0);
	return vec4(mix(mix(col, vec3(0.78, 0.83, 0.90), 0.75), vec3(1.0), clamp(edge + smear * 0.5, 0.0, 1.0)), a);
}

// 立起來的焰幕：UV.y 是高度，底下是燒白的刃口，火舌往上竄、往後拖
vec4 burn(vec2 p, float old, float tip, vec3 col) {
	float y = p.y / max(0.05, smoothstep(0.0, 0.8, tip));
	float x = p.x * 1.0 + y * 0.42;      // 火舌往後拖
	float n = g(x * 0.060, y * 0.020 - TIME * 0.05) * 0.50 + g(x * 0.15 + 0.3, y * 0.050 - TIME * 0.11) * 0.32 + g(x * 0.34, y * 0.13 - TIME * 0.2) * 0.18;
	float d = (1.0 - y) * 0.92 + (n - 0.5) * 2.1 * smoothstep(0.04, 0.45, y) - old * 1.1 - smoothstep(0.70, 1.0, y) * 0.9;
	float a = smoothstep(0.06, 0.26, d) * smoothstep(0.0, 0.10, p.y);
	vec3 c = mix(vec3(0.20, 0.12, 0.78), col, smoothstep(0.14, 0.52, d));
	return vec4(mix(c, vec3(1.0), smoothstep(0.56, 0.86, d)), a);
}

void fragment() {
	vec4 q = style == 0 ? flow(UV, UV2.x, UV2.y, COLOR.rgb) : style == 1 ? cel(UV, UV2.x, UV2.y, COLOR.rgb) : style == 2 ? steel(UV, UV2.x, UV2.y, COLOR.rgb) : burn(UV, UV2.x, UV2.y, COLOR.rgb);
	q.a *= COLOR.a;
	ALBEDO = q.rgb * q.a;
	ALPHA = q.a * (style == 1 ? 1.0 : 0.80) * COLOR.a;      // 低於 1 的部分會往上加亮，光才會「發光」；動畫分色要乾淨，不加亮
}
