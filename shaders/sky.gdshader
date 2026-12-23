shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "common.gdshaderinc"
// 天空：漸層加像素雲
varying vec3 d;
void vertex() { d = VERTEX; }
void fragment() {
	vec3 v = normalize(d);
	float h = clamp(v.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.60, 0.75, 0.87), vec3(0.36, 0.59, 0.82), pow(h, 0.7));
	vec2 p = v.xz / (v.y + 0.18) * 2.2 + vec2(TIME * 0.006, 0.0);
	p = floor(p * 26.0) / 26.0;
	float n = ns(vec3(p, 1.0)) * 0.5 + ns(vec3(p * 2.1, 4.0)) * 0.3 + ns(vec3(p * 4.7, 9.0)) * 0.2;
	float s = ns(vec3(p + vec2(0.10, 0.14), 1.0)) * 0.5 + ns(vec3((p + vec2(0.10, 0.14)) * 2.1, 4.0)) * 0.3 + 0.1;
	vec3 cl = mix(vec3(0.95, 0.96, 0.97), vec3(0.72, 0.81, 0.90), step(0.47, s));
	c = mix(c, cl, step(0.53, n) * smoothstep(0.0, 0.14, v.y) * 0.85);
	ALBEDO = to_lin(c);
}
