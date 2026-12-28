#include "res://shaders/air.gdshaderinc"
#include "res://shaders/land.gdshaderinc"
// 大地圖的地形。配色和 ground.gdshader 同一套，路、沙灘、梯田、鹽田由貼圖決定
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
void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_pos.y = land_dot(w_pos.xz) - UV.x;      // UV.x 是裙邊往下垂幾公尺，遮住遠近兩種網格的接縫
	VERTEX.y = w_pos.y;
}
void fragment() {
	vec2 p = w_pos.xz, uv = land_uv(p);
	vec4 face = texture(face_tex, uv), form = texture(form_tex, uv);
	vec3 n = vec3(form.r * 2.0 - 1.0, 0.0, form.g * 2.0 - 1.0); n.y = sqrt(max(0.02, 1.0 - dot(n.xz, n.xz))); n = normalize(n);
	float far = distance(p, CAMERA_POSITION_WORLD.xz), shore = shore_of(form);
	vec3 big = texture(noise_l, p / 64.0).rgb;
	float fine = texture(noise_n, p * (24.0 / 256.0)).r;
	float a = big.g * 0.6 + fine * 0.52;
	float tone = big.g * 0.62 + texture(noise_l, p.yx / 23.0).b * 0.38 + (fine - 0.5) * 0.16 + (face.b * 1.275 - 0.5) * 0.30;
#ifdef OIL
	float v; vec3 g = sod(p, tone, v);
#else
	float v = texture(grass_tex, p / 4.0).r;
	v = clamp(v * mix(0.62, 1.12, texture(noise_l, p / 17.0).r), 0.0, 1.0);
	vec3 g = herb(v * 0.92, tone, 0.5);
#endif
	g *= mix(vec3(1.0), vec3(0.62, 0.68, 0.74), form.a * smoothstep(40.0, 160.0, far) * 0.8);      // 遠處的樹林底下是暗的
	float pad = face.a > 0.75 ? 0.0 : smoothstep(0.15, 0.40, face.a), salt = smoothstep(0.80, 0.95, face.a);
	float flat_ = smoothstep(0.90, 0.985, n.y);
#ifdef OIL
	const vec3 rice0 = vec3(0.30, 0.24, 0.12), rice1 = vec3(0.62, 0.50, 0.26), brine = vec3(0.245, 0.275, 0.285), crust = vec3(0.60, 0.595, 0.575);
#else
	const vec3 rice0 = vec3(0.50, 0.36, 0.13), rice1 = vec3(0.86, 0.66, 0.26), brine = vec3(0.30, 0.38, 0.45), crust = vec3(0.62, 0.65, 0.68);
#endif
	g = mix(g, mix(vec3(0.30, 0.34, 0.15), mix(rice0, rice1, v), flat_), pad);      // 梯田：平的是稻子，階梯的立面是草
#ifdef OIL
	float dh; vec3 d = mud(p, big.b, dh);
#else
	vec3 d = texture(dirt_tex, p / 4.0).rgb * mix(0.80, 1.14, big.b);
#endif
	float edge = face.r * 6.4 - 4.0;      // 大於 0 是踩實的路面
	edge = max(edge, (a - 0.86) * 7.0 * step(0.9, n.y) * (1.0 - pad));
#ifdef OIL
	float m = smoothstep(-0.35, 0.45, edge + (fine - 0.5) * 1.5 + (dh - v) * 1.4);
#else
	float m = STEPS(smoothstep(-0.55, 0.75, edge + (fine - 0.5) * 1.9 + (v - 0.45) * -0.9));
#endif
	vec3 c = mix(g, d, m);
	vec3 s = mix(vec3(0.60, 0.51, 0.40), vec3(0.86, 0.77, 0.61), clamp(v * 0.45 + fine * 0.5 + big.r * 0.3 - 0.1, 0.0, 1.0));
	float sand = smoothstep(0.30, 0.62, face.g + (fine - 0.5) * 0.5);
	c = mix(c, s, STEPS(sand));
	if (salt > 0.0) {      // 鹽田：一格一格淺淺的鹽水，中間隔著土埂
		vec2 k = abs(fract(p / vec2(7.0, 5.5)) - 0.5);
		float bank = step(0.455, max(k.x, k.y));
		c = mix(c, mix(mix(brine, crust, STEPS(smoothstep(0.42, 0.74, big.g * 0.5 + fine * 0.5))), d * 1.1, bank), salt);
	}
	vec3 b = pow(abs(n), vec3(3.0)); b /= b.x + b.y + b.z;
	float bare = smoothstep(0.86, 0.66, n.y + (a - 0.55) * 0.34 + (fine - 0.5) * 0.16) * (1.0 - pad);
	bare = STEPS(bare);
	if (bare > 0.0) {
		vec3 r = texture(rock_tex, w_pos.zy * vec2(1.0, -1.0) / 9.0).rgb * b.x + texture(rock_tex, p / 9.0).rgb * b.y + texture(rock_tex, w_pos.xy * vec2(1.0, -1.0) / 9.0).rgb * b.z;
		float hi = texture(noise_l, vec2(p.x + p.y, w_pos.y * 2.2) / 60.0).b;
		c = mix(c, r * mix(vec3(0.60, 0.60, 0.70), vec3(1.00, 0.92, 0.88), hi), bare);
	}
	c *= mix(vec3(1.0), vec3(0.58, 0.60, 0.66), smoothstep(1.0, 0.1, w_pos.y) * smoothstep(12.0, 4.0, shore + (fine - 0.5) * 4.0));      // 潮水剛退的濕沙
	ALBEDO = c;
#ifdef OIL
	leafy = 0.0;
	EMISSION = c * mix(DOWN_O, UP_O, n.y * 0.5 + 0.5);
#endif
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AIR(w_pos, 1.0)
}
