#include "res://shaders/air.gdshaderinc"
// 地形：草色隨地點在綠、赭黃、鏽紅之間變化，和草叢同一套顏色；泥路邊緣慢慢混進草裡；岩壁是整片岩層
uniform sampler2D grass_tex : source_color, GRAIN, repeat_enable;
uniform sampler2D dirt_tex : source_color, GRAIN, repeat_enable;
uniform sampler2D rock_tex : source_color, GRAIN, repeat_enable;
#ifdef OIL
uniform sampler2D litter_tex : source_color, GRAIN, repeat_enable;      // 落葉與枯草，乾的地方用
#include "res://shaders/light_o.gdshaderinc"
#endif
uniform sampler2D noise_n : GRAIN, repeat_enable;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
varying vec3 w_pos;
#ifdef OIL
#include "res://shaders/soil_o.gdshaderinc"
#endif
varying vec3 w_nor;
void vertex() { w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; w_nor = NORMAL; }
void fragment() {
	vec3 n = normalize(w_nor), q = floor(w_pos * 24.0) / 24.0;
	vec2 p = w_pos.xz;
	vec3 big = texture(noise_l, p / 64.0).rgb;
	float fine = texture(noise_n, p * (24.0 / 256.0)).r;
	float a = big.g * 0.6 + fine * 0.52;
	float tone = big.g * 0.62 + texture(noise_l, p.yx / 23.0).b * 0.38 + (fine - 0.5) * 0.16;
#ifdef OIL
	float v, dh; vec3 g = sod(p, tone, v), d = mud(p, big.b, dh);
	q = w_pos;
#else
	float v = texture(grass_tex, p / 4.0).r;
	v = clamp(v * mix(0.62, 1.12, texture(noise_l, p / 17.0).r), 0.0, 1.0);
	vec3 g = herb(v * 0.92, tone, 0.5);
	vec3 d = texture(dirt_tex, p / 4.0).rgb * mix(0.80, 1.14, big.b);
#endif
	float road = abs(q.x - 6.0 * sin(q.z * 0.08) - 3.0 * sin(q.z * 0.031 + 2.0));
	float square = length((q.xz - vec2(-1.2, -31.5)) * vec2(1.0, 0.8));
	float edge = max(1.55 - road, (5.8 - square) * 0.7);      // 大於 0 是踩實的路面
	edge = max(edge, (a - 0.80) * 7.0 * step(0.9, n.y));
#ifdef OIL
	float m = smoothstep(-0.35, 0.45, edge + (fine - 0.5) * 1.5 + (dh - v) * 1.4);
#else
	float m = STEPS(smoothstep(-0.55, 0.75, edge + (fine - 0.5) * 1.9 + (v - 0.45) * -0.9));
#endif
	vec3 c = mix(g, d, m);
	vec3 b = pow(abs(n), vec3(3.0)); b /= b.x + b.y + b.z;
	vec3 r = texture(rock_tex, w_pos.zy * vec2(1.0, -1.0) / 9.0).rgb * b.x + texture(rock_tex, p / 9.0).rgb * b.y + texture(rock_tex, w_pos.xy * vec2(1.0, -1.0) / 9.0).rgb * b.z;
	float hi = texture(noise_l, vec2(w_pos.x + w_pos.z, w_pos.y * 2.2) / 60.0).b;
	r *= mix(vec3(0.60, 0.60, 0.70), vec3(1.00, 0.92, 0.88), hi);
	float bare = smoothstep(0.86, 0.66, n.y + (a - 0.55) * 0.34 + (fine - 0.5) * 0.16);
	c = mix(c, r, STEPS(bare));
	float wet = smoothstep(-0.80, -1.25, w_pos.y) * step(length(p), 60.0);
	c = mix(c, mix(texture(rock_tex, p / 5.0).rgb, d, 0.4) * vec3(0.50, 0.62, 0.74), EDGE(0.35, wet + (a - 0.5) * 0.6) * step(w_pos.y, -0.7));
	ALBEDO = c;
#ifdef OIL
	leafy = 0.0;
	EMISSION = c * mix(DOWN_O, UP_O, n.y * 0.5 + 0.5);
#endif
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AIR(w_pos, 1.0)
}
