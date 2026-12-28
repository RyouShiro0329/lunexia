shader_type spatial;
render_mode specular_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/land.gdshaderinc"
#include "res://shaders/ripple.gdshaderinc"
// 海面：一大片跟著鏡頭走的平面。離岸近是淺綠、看得到沙，越遠越深；浪頭一排一排往岸邊推，碎在沙灘上
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
varying vec3 w_pos;
void vertex() { w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w_pos.xz; float far = distance(p, CAMERA_POSITION_WORLD.xz);
	float px = far < 40.0 ? 16.0 : (far < 120.0 ? 6.0 : 2.0);      // 越遠像素越大，不會閃
	vec2 q = floor(p * px) / px;
	vec2 uv = land_uv(p);
	float d = 48.0;
	if (all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)))) d = clamp(-shore_of(texture(form_tex, uv)), 0.0, 48.0);
	if (oil > 0.5) {
		vec3 v = normalize(CAMERA_POSITION_WORLD - w_pos), n = ripple(noise_l, p / 2.2, vec2(0.05, 0.03) * TIME, 0.34 * exp(-far / 160.0) + 0.05);
		float w = texture(noise_l, p / 37.0 + TIME * 0.006).r, fine = texture(noise_l, p / 4.7 - TIME * 0.02).g;
		vec3 c = mix(vec3(0.215, 0.330, 0.310), vec3(0.060, 0.135, 0.175), smoothstep(0.0, 30.0, d + (w - 0.5) * 12.0));
		c = mix(c, vec3(0.420, 0.390, 0.290), smoothstep(4.5, 0.0, d) * 0.6);      // 淺到看得見沙
		c = mirror(c, n, v);
		float roll = fract(d / 11.0 + TIME * 0.065 + w * 0.8);
		float foam = smoothstep(1.4 + 0.7 * sin(TIME * 0.7 + w * 9.0), 0.0, d + (fine - 0.5) * 2.6);
		foam = max(foam, smoothstep(0.86, 0.97, roll) * smoothstep(0.42, 0.66, fine) * smoothstep(20.0, 8.0, d));
		ALBEDO = vec3(0.0);
		EMISSION = mix(c, vec3(0.78, 0.81, 0.80), foam * 0.85);
		AIR(w_pos, 1.0)
	} else {
	float w = ns(vec3(q * 0.16, TIME * 0.22));
	vec3 a = texture(tex, p / 3.6 + vec2(0.05, 0.03) * TIME + w * 0.10).rgb, b = texture(tex, p / 6.1 - vec2(0.02, 0.045) * TIME + 0.37).rgb;
	float lum = mix(dot(min(a, b), vec3(0.3, 0.59, 0.11)), 0.42, smoothstep(50.0, 200.0, far));
	vec3 deep = mix(vec3(0.050, 0.125, 0.205), vec3(0.120, 0.250, 0.340), smoothstep(0.28, 0.62, lum + (w - 0.5) * 0.25));
	vec3 shoal = mix(vec3(0.115, 0.330, 0.360), vec3(0.270, 0.540, 0.520), smoothstep(0.25, 0.65, lum + (w - 0.5) * 0.3));
	float k = smoothstep(0.0, 34.0, d + (w - 0.5) * 9.0);
	k = floor(k * 7.0 + 0.5) / 7.0;
	vec3 c = mix(shoal, deep, k);
	c = mix(c, vec3(0.62, 0.62, 0.50), smoothstep(3.6, 0.0, d) * 0.45);      // 淺到看得見沙
	float n = ns(vec3(q * 0.5, TIME * 0.35)), roll = fract(d / 11.0 + TIME * 0.065 + w * 0.55);
	float foam = step(d + (n - 0.5) * 2.2, 0.9 + 0.7 * sin(TIME * 0.7 + w * 7.0));
	foam = max(foam, step(0.94 - 0.05 * smoothstep(12.0, 3.0, d), roll) * step(0.36, n) * smoothstep(20.0, 12.0, d));
	c = mix(c, vec3(0.80, 0.88, 0.93), foam);
	vec3 v = normalize(w_pos - CAMERA_POSITION_WORLD);      // 逆光時海面的碎光
	float glit = pow(max(dot(reflect(v, normalize(vec3((n - 0.5) * 0.22, 1.0, (w - 0.5) * 0.22))), SUN_DIR), 0.0), 26.0);
	c += vec3(1.0, 0.86, 0.66) * step(0.30, glit * (0.4 + n)) * 0.45 * (1.0 - foam);
	ALBEDO = c;
	AIR(w_pos, 1.0)
	}
}
