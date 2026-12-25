shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/pix/air.gdshaderinc"
// 像素寫實畫風的天空：地平線是和遠霧同色的藍紫，往上變淡藍，雲是大塊柔和的像素雲
varying vec3 d;
void vertex() { d = VERTEX; }
void fragment() {
	vec3 v = normalize(d);
	float h = clamp(v.y, 0.0, 1.0);
	float s = max(dot(normalize(v.xz + 1e-4), normalize(SUN_DIR.xz)), 0.0);
	vec3 low = mix(vec3(0.62, 0.69, 0.86), vec3(0.82, 0.72, 0.83), s * s * 0.50);
	vec3 c = mix(low, vec3(0.45, 0.66, 0.84), pow(h, 0.55));
	vec2 p = v.xz / (v.y + 0.30) * 1.7 + vec2(TIME * 0.004, 0.0);
	p = floor(p * 22.0) / 22.0;
	float n = ns(vec3(p, 1.0)) * 0.56 + ns(vec3(p * 2.3, 4.0)) * 0.28 + ns(vec3(p * 5.1, 9.0)) * 0.16;
	float u = ns(vec3(p + vec2(0.12, 0.16), 1.0)) * 0.56 + ns(vec3((p + vec2(0.12, 0.16)) * 2.3, 4.0)) * 0.28 + 0.08;
	vec3 cl = mix(vec3(0.80, 0.82, 0.90), vec3(0.62, 0.70, 0.84), step(0.50, u));
	c = mix(c, cl, (step(0.52, n) * 0.6 + step(0.57, n) * 0.4) * smoothstep(0.04, 0.20, v.y) * 0.62);
	ALBEDO = c;
}
