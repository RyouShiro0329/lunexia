shader_type spatial;
render_mode specular_disabled, diffuse_lambert_wrap;
#include "common.gdshaderinc"
// 地形：草地、泥土小徑、岩壁。交界以像素為單位切換
uniform sampler2D grass_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D noise_n : filter_nearest_mipmap, repeat_enable;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
varying vec3 w_pos;
varying vec3 w_nor;
void vertex() { w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; w_nor = NORMAL; }
void fragment() {
	vec3 n = normalize(w_nor), q = floor(w_pos * 20.0) / 20.0;
	vec2 p = w_pos.xz;
	vec3 big = texture(noise_l, p / 64.0).rgb;
	float a = big.g * 0.6 + texture(noise_n, p * (20.0 / 256.0)).r * 0.52;
	vec3 g = texture(grass_tex, p / 4.0).rgb;
	g *= mix(0.78, 1.22, big.b);
	vec3 d = texture(dirt_tex, p / 4.0).rgb;
	float road = abs(q.x - 6.0 * sin(q.z * 0.08) - 3.0 * sin(q.z * 0.031 + 2.0));
	float m = max(step(road + (a - 0.55) * 4.2, 1.35), step(0.76, a) * step(0.93, n.y));
	float square = length((q.xz - vec2(-1.2, -31.5)) * vec2(1.0, 0.8));      // 村莊廣場踩實的泥地
	m = max(m, step(square + (a - 0.55) * 6.0, 5.6));
	vec3 c = mix(g, d, m);
	vec3 b = pow(abs(n), vec3(3.0)); b /= b.x + b.y + b.z;
	vec3 r = texture(rock_tex, w_pos.zy * vec2(1.0, -1.0) / 6.4).rgb * b.x + texture(rock_tex, p / 6.4).rgb * b.y + texture(rock_tex, w_pos.xy * vec2(1.0, -1.0) / 6.4).rgb * b.z;
	r *= mix(0.72, 1.2, texture(noise_l, vec2(w_pos.x + w_pos.z, w_pos.y * 2.2) / 60.0).b);
	c = mix(c, r * vec3(1.0, 0.97, 0.93), step(n.y + (a - 0.55) * 0.35, 0.74));
	// 河床：碎石，水面下偏暗
	float wet = smoothstep(-0.80, -1.25, w_pos.y) * step(length(p), 60.0);
	c = mix(c, mix(texture(rock_tex, p / 3.2).rgb, d, 0.35) * vec3(0.62, 0.78, 0.86), step(0.35, wet + (a - 0.5) * 0.6) * step(w_pos.y, -0.7));
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
