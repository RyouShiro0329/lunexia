shader_type canvas_item;
// 最後一道調色：暗角、受傷泛紅、低血量褪色、魔眼視野
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float eye = 0.0;
uniform float dark = 0.0;          // 換場景時的黑幕
uniform float punch = 0.0;         // 重擊瞬間的色散
uniform float rush = 0.0;          // 奮力一擊：畫面從中間往四周拉開
uniform float cut = 0.0;           // 次元斬：畫面沿著裂縫錯開
uniform float seams = 0.0;
uniform float flash = 0.0;
uniform float neg = 0.0;
uniform float aspect = 1.8;
uniform vec3 lines[7];              // 次元斬的切線（法線 xy、距離），由 Rift 每格算好
uniform vec2 spans[7];              // 每條切線從哪裡到哪裡，超出刀痕的地方不切（不然會一路劃進地面）
uniform vec4 safe = vec4(0.0);      // 主角的位置（xy）與範圍（zw），這裡不錯開
uniform float drain = 0.0;         // 世界褪成冷灰
// 寫實畫風：把線性亮度壓回螢幕（類膠片曲線），亮部偏暖、暗部偏冷
uniform float expo = 0.62;
vec3 film(vec3 x) {
	x *= 2.0 * expo;
	x = mix(vec3(dot(x, vec3(0.2126, 0.7152, 0.0722))), x, 0.94);
	x = (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14);
	x = pow(clamp(x, 0.0, 1.0), vec3(1.0 / 2.2));
	float l = dot(x, vec3(0.3, 0.59, 0.11));
	return x * mix(vec3(0.965, 0.995, 1.045), vec3(1.03, 1.0, 0.955), smoothstep(0.1, 0.8, l));
}
void fragment() {
	vec2 uv = UV;
	float crack = 0.0;
	if (seams > 0.5) {
		vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
		for (int i = 0; i < 7; i++) {
			float f = float(i);
			if (f >= seams) break;
			if (dot(lines[i].xy, lines[i].xy) < 0.5) continue;
			vec2 n = lines[i].xy;
			float d = dot(p, n) - lines[i].z;
			float s = dot(p, vec2(-n.y, n.x));
			float on = smoothstep(spans[i].x, spans[i].x + 0.06, s) * smoothstep(spans[i].y, spans[i].y - 0.06, s);
			uv += vec2(-n.y / aspect, n.x) * sign(d) * cut * (0.35 + fract(f * 0.371 + 0.2)) * on;
			crack += smoothstep(0.0035 + cut * 0.05, 0.0, abs(d)) * min(1.0, cut * 60.0) * on;
		}
		float k = safe.z > 0.0 ? smoothstep(0.75, 1.25, length((p - safe.xy) / safe.zw)) : 1.0;
		uv = mix(UV, uv, k);
		crack *= k * 0.6;
		uv = 1.0 - abs(1.0 - abs(uv));      // 錯開後露出的邊緣用鏡射補
	}
	vec2 q = UV - 0.5;
	float r = length(q * vec2(1.0, 0.86));
	vec3 c;
	if (rush > 0.01) {
		vec2 o = q * min(rush, 1.0) * 0.16 * smoothstep(0.10, 0.45, r);
		c = vec3(0.0);
		for (int i = 0; i < 6; i++) c += texture(TEXTURE, uv - o * float(i) / 6.0).rgb;
		c /= 6.0;
	} else if (punch > 0.01) {
		vec2 o = q * punch * 0.03;
		c = vec3(texture(TEXTURE, uv + o).r, texture(TEXTURE, uv).g, texture(TEXTURE, uv - o).b);
	} else c = texture(TEXTURE, uv).rgb;
	c = film(c);
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g), low * 0.45);
	c = mix(c, vec3(g) * vec3(0.80, 0.88, 1.06), drain * (1.0 - 0.8 * smoothstep(0.10, 0.35, c.r - max(c.g, c.b))));      // 紅色留著：圍巾、眼睛
	vec3 e = mix(vec3(g) * vec3(0.62, 0.66, 0.80), c * vec3(1.25, 0.9, 0.9), clamp((c.r - max(c.g, c.b)) * 3.0, 0.0, 1.0));
	c = mix(c, e, eye * 0.85);
	float v = smoothstep(0.34, 0.80, r);
	c *= 1.0 - v * (0.42 + 0.3 * eye);
	c += vec3(0.62, 0.05, 0.05) * v * (hurt + low * 0.35 * (0.7 + 0.3 * sin(TIME * 5.0)) + eye * 0.35);
	c = mix(c, vec3(0.90, 0.92, 0.96), min(1.0, crack * 0.85));
	if (neg > 0.0) c = mix(c, vec3(1.0 - smoothstep(0.25, 0.55, dot(c, vec3(0.3, 0.59, 0.11)))) * vec3(0.93, 0.95, 0.98), step(0.3, neg));
	c = mix(c, vec3(0.95, 0.97, 1.0), flash);
	COLOR = vec4(c * (1.0 - dark), 1.0);
}
