shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/real/lit.gdshaderinc"
// 地形（寫實）：實拍草地、泥土、岩壁，依高低起伏自然交界
uniform sampler2D grass_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
varying vec3 w_pos;
varying vec3 w_nor;
void vertex() { w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; w_nor = NORMAL; }
void fragment() {
	vec3 n = normalize(w_nor);
	vec2 p = w_pos.xz;
	vec3 big = texture(noise_l, p / 64.0).rgb, mid = texture(noise_l, p / 17.0 + 0.3).rgb;
	float a = big.g * 0.6 + mid.r * 0.52;
	float road = abs(p.x - 6.0 * sin(p.y * 0.08) - 3.0 * sin(p.y * 0.031 + 2.0));
	float m = max(smoothstep(0.55, -0.55, road + (a - 0.55) * 3.4 - 0.95), smoothstep(0.80, 0.92, a) * step(0.93, n.y));
	float square = length((p - vec2(-1.2, -31.5)) * vec2(1.0, 0.8));
	m = max(m, smoothstep(0.7, -0.7, square + (a - 0.55) * 5.0 - 5.0));
	float wet = smoothstep(-0.55, -1.15, w_pos.y) * step(length(p), 60.0);
	float far = smoothstep(18.0, 60.0, length(VERTEX));
	vec3 g = lin(texture(grass_tex, p / 2.6).rgb);
	vec3 g2 = lin(texture(grass_tex, p.yx / 11.0 + 0.4).rgb);
	g = mix(g, g2, 0.35 + 0.4 * far) * mix(0.80, 1.55, big.b) * mix(vec3(0.46, 0.47, 0.25), vec3(0.34, 0.43, 0.22), mid.g);
	vec3 gn = texture(grass_n, p / 2.6).rgb;
	vec3 d = lin(texture(dirt_tex, p / 3.0).rgb) * mix(0.42, 0.68, mid.b);
	vec3 dn = texture(dirt_n, p / 3.0).rgb;
	float h = clamp(m * 1.0 + (dn.b - gn.b) * 0.6 + (mid.r - 0.5) * 0.35 * step(0.02, m) , 0.0, 1.0);
	h = smoothstep(0.30, 0.70, h);
	vec3 c = mix(g, d, h);
	vec3 q = mix(gn, dn, h);
	vec2 t = q.xy * 2.0 - 1.0;
	vec3 nn = normalize(n + vec3(t.x, 0.0, -t.y) * 0.9);
	float ro = q.b;
	float rk = smoothstep(0.84, 0.70, n.y + (a - 0.55) * 0.30);
	if (rk > 0.01) {
		vec3 b = pow(abs(n), vec3(5.0)); b /= b.x + b.y + b.z;
		vec2 u0 = w_pos.zy * vec2(1.0, -1.0) / 5.6, u1 = w_pos.xy * vec2(1.0, -1.0) / 5.6;
		vec3 r = texture(rock_tex, u0).rgb * b.x + texture(rock_tex, p / 5.6).rgb * b.y + texture(rock_tex, u1).rgb * b.z;
		r = lin(r) * mix(0.28, 0.70, texture(noise_l, vec2(w_pos.x + w_pos.z, w_pos.y * 2.2) / 60.0).b);
		vec3 s0 = texture(rock_n, u0).rgb, s1 = texture(rock_n, u1).rgb;
		vec3 rn = normalize(n + (vec3(0.0, -(s0.y * 2.0 - 1.0), s0.x * 2.0 - 1.0) * b.x + vec3(s1.x * 2.0 - 1.0, -(s1.y * 2.0 - 1.0), 0.0) * b.z) * 1.6);
		float ms = smoothstep(0.45, 0.75, rn.y + mid.g * 0.3) * 0.8;      // 岩架上長草
		c = mix(c, mix(r, g * 0.8, ms), rk);
		nn = normalize(mix(nn, rn, rk));
		ro = mix(ro, 0.82, rk);
	}
	vec3 bed = lin(texture(rock_tex, p / 2.2).rgb) * vec3(0.42, 0.44, 0.40);
	c = mix(c, bed, smoothstep(0.2, 0.6, wet));
	float bank = smoothstep(-0.25, -0.65, w_pos.y) * step(length(p), 60.0);      // 水邊的土是濕的，顏色深、會反光
	c *= 2.1 - 0.95 * bank;
	ro = mix(ro, 0.35, bank * 0.7);
	float ao = mix(0.72, 1.0, q.b);
	FOG = haze(w_pos, CAMERA_POSITION_WORLD);
	ALBEDO = c * K;
	EMISSION = c * hemi(nn.y) * ao * 1.05 * K;
	ROUGHNESS = clamp(ro, 0.3, 1.0);
	SPECULAR = mix(0.04, 0.40, bank);      // 只有濕的地方反光，不然整片草地會被陽光洗成灰白
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
