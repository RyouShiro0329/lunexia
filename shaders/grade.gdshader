shader_type canvas_item;
// 最後一道調色：暗角、受傷泛紅、低血量褪色、魔眼視野
#include "tone.gdshaderinc"
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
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
uniform vec2 dots = vec2(0.0);      // 斜俯視：低解析度的寬高，顏色收成幾階加網點。0 是關
uniform float calm = 0.0;          // 減少閃光（CalmView）：一小塊畫面的亮度最多可以離最近的平均多遠，0 是關
uniform sampler2D calm_now : filter_linear, repeat_disable;
uniform sampler2D calm_past : filter_linear, repeat_disable;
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
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g), low * 0.45);
	c = mix(c, vec3(g) * vec3(0.80, 0.88, 1.06), drain * (1.0 - 0.8 * smoothstep(0.10, 0.35, c.r - max(c.g, c.b))));      // 紅色留著：圍巾、眼睛
	vec3 e = mix(vec3(g) * vec3(0.62, 0.66, 0.80), c * vec3(1.25, 0.9, 0.9), clamp((c.r - max(c.g, c.b)) * 3.0, 0.0, 1.0));
	c = mix(c, e, eye * 0.85);
	float v = smoothstep(0.34, 0.80, r);
	c *= 1.0 - v * (0.26 + 0.4 * eye);
	c += vec3(0.62, 0.05, 0.05) * v * (hurt + low * 0.35 * (0.7 + 0.3 * sin(TIME * 5.0)) + eye * 0.35);
	c = mix(c, vec3(0.90, 0.92, 0.96), min(1.0, crack * 0.85));
	if (neg > 0.0) c = mix(c, vec3(1.0 - smoothstep(0.25, 0.55, dot(c, vec3(0.3, 0.59, 0.11)))) * vec3(0.93, 0.95, 0.98), step(0.3, neg));
	c = mix(c, vec3(0.95, 0.97, 1.0), flash);
	c = tone(c) * (1.0 - smoothstep(0.30, 0.85, r) * 0.19 * oil);
	if (dots.x > 0.0) {
		ivec2 o = ivec2(floor(UV * dots)) & ivec2(3);
		c = floor(c * 26.0 + (BAYER[o.y * 4 + o.x] + 0.5) / 16.0) / 26.0;
	}
	if (calm > 0.0) {
		vec3 a = pow(textureLod(calm_now, UV, 0.0).rgb, vec3(2.2)), b = pow(textureLod(calm_past, UV, 0.0).rgb, vec3(2.2)), d = a - b;
		float far = max(abs(dot(d, vec3(0.2126, 0.7152, 0.0722))), 0.6 * abs(max(0.0, a.r - a.g - a.b) - max(0.0, b.r - b.g - b.b)));      // 紅色閃爍的標準更嚴，另外算
		vec3 to = b + d * min(1.0, calm / max(far, 0.0001));
		vec3 k = pow(max(c, vec3(0.0)), vec3(2.2)) * min(vec3(1.0), to / max(a, vec3(0.0001))) + max(vec3(0.0), to - a);      // 太亮就壓暗，太暗就補回剛才的亮度
		c = pow(k, vec3(1.0 / 2.2));
	}
	COLOR = vec4(c * (1.0 - dark), 1.0);
}
