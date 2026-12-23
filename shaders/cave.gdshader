shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "common.gdshaderinc"
// 礦坑地形：光影事先烘在頂點色（rgb 冷光、a 火光），再疊上玩家身邊的微光
global uniform vec3 player_pos;
global uniform vec4 lamp;
uniform sampler2D rock_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D noise_n : filter_nearest_mipmap, repeat_enable;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
varying vec3 w_pos;
varying vec3 w_nor;
varying vec4 li;
void vertex() { w_pos = VERTEX; w_nor = NORMAL; li = COLOR; }
void fragment() {
	vec3 n = normalize(w_nor);
	vec3 b = pow(abs(n), vec3(4.0)); b /= b.x + b.y + b.z;
	vec3 r = texture(rock_tex, w_pos.zy * vec2(1.0, -1.0) / 6.4).rgb * b.x + texture(rock_tex, w_pos.xz / 6.4).rgb * b.y + texture(rock_tex, w_pos.xy * vec2(1.0, -1.0) / 6.4).rgb * b.z;
	vec3 big = texture(noise_l, vec2(w_pos.x + w_pos.z * 0.8, w_pos.y * 1.6) / 40.0).rgb;
	r *= mix(0.72, 1.18, big.b);
	r = mix(r, r * vec3(0.72, 0.98, 1.10), step(0.62, big.g) * 0.55);
	float a = texture(noise_l, w_pos.xz / 44.0).g * 0.6 + texture(noise_n, w_pos.xz * (20.0 / 256.0)).r * 0.54;
	vec3 d = texture(dirt_tex, w_pos.xz / 4.0).rgb * vec3(0.80, 0.80, 0.86);
	vec3 c = mix(r, d, step(0.80, n.y + (a - 0.55) * 0.5));
	float fl = 0.86 + 0.14 * sin(TIME * 8.0 + w_pos.x * 0.9 + sin(TIME * 13.0) * 0.7);
	vec3 pv = w_pos - player_pos - vec3(0.0, 1.1, 0.0);
	float pd = 1.0 - clamp(length(pv) / lamp.a, 0.0, 1.0);
	float pn = clamp(dot(n, -normalize(pv)) * 0.6 + 0.4, 0.0, 1.0);
	ALBEDO = c * cave_light(li.rgb, li.a, fl, lamp.rgb * pd * pd * pn, floor(w_pos * 20.0));
}
