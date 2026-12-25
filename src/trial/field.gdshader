shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 新版次元斬蓄力時的地面：刀刃一樣的弧往外掃，掃過的地方空間龜裂、露出後面的黑空。
// COLOR.r：0 圓盤（UV.x 角度、UV.y 離中心多遠）、1 裂痕（UV.x 橫越裂痕 -1～1、UV.y 離中心多遠、COLOR.g 亂數）
uniform float u = 0.0;              // 掃到哪裡，1 是整個範圍
uniform float now = 0.0;
uniform float lit = 0.0;            // 蓄滿那一下、碎開那一下全部亮起
uniform float full = 0.0;           // 蓄滿之後
uniform float fade = 1.0;
uniform float reach = 15.0;
uniform bool cracks = true;          // 碎開時只有往外衝的刀弧，不再冒出裂痕
uniform sampler2D grain : filter_linear, repeat_enable;
varying float kind;

void vertex() {
	kind = COLOR.r;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v *= 1.0 - min(0.9, length(v) * 0.07) / length(v);      // 往鏡頭靠一點，草才不會整片蓋住
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

// 一圈裡有 n 道刀弧，頭粗尾尖。回傳 0～1 的粗細
float blade(float turn, float n) {
	float k = fract(turn * n);
	return pow(k, 1.8) * smoothstep(1.0, 0.97, k);
}

void fragment() {
	vec3 silver = vec3(0.80, 0.86, 0.95);
	vec2 s = FRAGCOORD.xy / VIEWPORT_SIZE.y;
	vec2 cell = floor(s * 150.0);
	float star = 0.8 * step(0.95, fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5)) * smoothstep(0.42, 0.10, length(fract(s * 150.0) - 0.5));
	float r = UV.y, a = 0.0;
	vec3 c = silver;
	if (kind > 0.5) {                       // 裂痕：前緣掃過才裂開，中間是黑空、兩邊亮
		float past = u - r;
		if (past < 0.0 || !cracks) discard;
		float open = smoothstep(0.0, 0.12, past);
		float n = texture(grain, vec2(r * 2.6 + COLOR.g * 5.0, COLOR.g * 3.0)).r - 0.5, n2 = texture(grain, vec2(r * 9.0 + COLOR.g, 0.7)).r - 0.5;
		float x = UV.x + n * 0.30 + n2 * 0.16, w = 0.36 * open * (0.75 + n * 1.1);      // 邊緣參差，不是等寬的管子
		float hot = exp(-past * 13.0) + lit + full * (0.30 + 0.22 * sin(now * 6.0 - r * 10.0 + COLOR.g * 4.0));
		float d = abs(x) - w;
		float edge = 1.0 - smoothstep(0.0, max(0.09, fwidth(UV.x) * 0.9), abs(d));
		edge *= mix(0.25, 1.0, smoothstep(0.25, -0.25, x / max(w, 0.05)));      // 一邊亮一邊暗，才有往下陷的感覺
		float glow = exp(-max(d, 0.0) * 6.5) * (1.0 - smoothstep(0.65, 1.0, abs(UV.x))) * step(0.0, d);
		float in_ = smoothstep(0.02, -0.05, d);
		float light = clamp(edge * (0.65 + hot) + glow * hot * 0.55 + in_ * hot * 0.35, 0.0, 1.0);
		c = mix(mix(vec3(0.008, 0.010, 0.026), vec3(0.06, 0.08, 0.20), smoothstep(0.35, 0.75, texture(grain, s * 0.12).r)) + star, mix(silver, vec3(1.0), clamp(hot, 0.0, 1.0)), light);
		a = max(in_ * 0.92, light);
	} else {
		float turn = UV.x, m = reach * 0.066;
		float n = texture(grain, vec2(turn * 2.0 - now * 0.05, r * reach * 0.62)).r * 0.8 + texture(grain, vec2(turn * 5.0, r * reach * 1.5)).r * 0.2;
		if (r < u) {                          // 掃過的地面：變暗，越靠近前緣越像另一個空間
			float near = smoothstep(u - 0.45, u, r);
			c = vec3(0.010, 0.013, 0.034);
			a = 0.24 + 0.40 * near * near;
		}
		float b = blade(turn + now * 0.10, 3.0);      // 前緣：三道追著跑的刀弧
		float d = (u - r) / (0.25 + 1.5 * b) * reach;
		float body = step(0.0, d) * (1.0 - smoothstep(0.25, 1.0, d)) * smoothstep(0.0, 0.35, n * 1.5 - d * 0.75) * smoothstep(0.02, 0.35, b);
		float line = 1.0 - smoothstep(0.0, 0.0030 / m + fwidth(r), abs(r - u));
		float b2 = blade(-turn + now * 0.07, 5.0);      // 裡面一圈反方向的細弧
		float q = (r - u * 0.60) / (0.08 + 0.42 * b2) * reach;
		body = max(body, step(0.0, q) * (1.0 - smoothstep(0.2, 1.0, q)) * smoothstep(0.05, 0.5, n * 1.4 - q * 0.6) * smoothstep(0.05, 0.5, b2) * 0.7);
		float rim = (1.0 - smoothstep(0.0, 0.003 / m + fwidth(r), abs(r - 0.992))) * (0.30 + 0.70 * step(0.35, fract(turn * 9.0 - now * 0.05)) ) * 0.6;      // 最外圈：範圍到這裡為止
		float light = clamp(max(max(body, line * (0.6 + 0.4 * b)), rim) * (1.0 + lit * 0.8 + full * 0.25), 0.0, 1.0);
		c = mix(c, mix(silver, vec3(1.0), max(light, lit)), light);
		a = max(a, light * 0.95);
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
