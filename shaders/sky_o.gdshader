shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#define OIL
#include "res://shaders/air.gdshaderinc"
// 厚塗寫實的天空：天頂到地平線的漸層、會捲的雲、往太陽的方向偏米黃
varying vec3 d;
void vertex() { d = VERTEX; }
float puff(vec2 p) {
	vec3 q = vec3(p, TIME * 0.012);
	q.xy += (vec2(ns(q * 1.3 + 7.0), ns(q * 1.3 + 19.0)) - 0.5) * 0.9;      // 先把座標揉一下，雲才會捲
	return ns(q) * 0.50 + ns(q * 2.1 + 3.0) * 0.25 + ns(q * 4.3 + 9.0) * 0.14 + ns(q * 9.1 + 5.0) * 0.075 + ns(q * 19.0) * 0.035;
}
void fragment() {
	vec3 v = normalize(d);
	float h = clamp(v.y, 0.0, 1.0), s = max(dot(v, SUN_DIR), 0.0);
	float f = max(dot(normalize(v.xz + 1e-4), normalize(SUN_DIR.xz)), 0.0);
	vec3 c = mix(vec3(0.770, 0.780, 0.757), vec3(0.278, 0.413, 0.574), pow(h, 0.52));
	c = mix(c, GLARE_O, min(1.0, (f * f * 0.45 * (1.0 - smoothstep(0.0, 0.55, h)) + pow(s, 7.0) * 0.55) * 0.4));
	c += vec3(1.0, 0.90, 0.72) * (smoothstep(0.9988, 0.9994, s) * 1.2 + pow(s, 90.0) * 0.35) * 0.64;
	vec2 p = v.xz / (v.y + 0.22) * 1.9 + vec2(TIME * 0.0035, TIME * 0.0012);
	float n = puff(p), u = ns(vec3(p + SUN_DIR.xz * 0.30, TIME * 0.012)) * 0.55 + ns(vec3(p + SUN_DIR.xz * 0.14, 3.0) * 2.1) * 0.35;
	vec3 lit = mix(vec3(0.980, 0.941, 0.855), vec3(0.554, 0.532, 0.483), smoothstep(-0.02, 0.62, u * 0.6 + (n - 0.5) * 1.1));      // 雲的亮面與暗面
	lit = mix(lit, GLARE_O * 1.08, pow(s, 3.0) * 0.24);
	c = mix(c, lit, smoothstep(0.53, 0.70, n) * smoothstep(0.02, 0.22, v.y) * 0.92);
	ALBEDO = mix(c, mix(FAR_O, GLARE_O, f * f * 0.18), smoothstep(0.13, 0.0, v.y) * 0.85);      // 貼著地平線的地方和遠霧同色
}
