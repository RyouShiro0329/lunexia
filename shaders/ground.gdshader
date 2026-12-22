shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
// 林地地面：苔、針葉落葉、小徑。筆觸斜向拉長
varying vec3 v_world;
varying vec3 f_col;

void vertex() { v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = v_world.xz;
	vec2 q = mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86)) * p;
	float a = ns(vec3(q.x * 0.09, q.y * 0.2, 1.0)) * 0.6 + ns(vec3(q.x * 0.3, q.y * 0.7, 4.0)) * 0.4;
	float s = ns(vec3(q.x * 0.7, q.y * 3.0, 7.0)), t = ns(vec3(q.x * 1.1, q.y * 5.2, 2.0));
	vec3 moss = vec3(0.38, 0.49, 0.25), mossl = vec3(0.50, 0.58, 0.29), dk = vec3(0.26, 0.37, 0.23), lit = vec3(0.50, 0.40, 0.27), dirt = vec3(0.47, 0.37, 0.26);
	vec3 c = mix(moss, mossl, smoothstep(0.5, 0.75, s)); c = mix(c, dk, step(0.62, t) * 0.7);
	float li = smoothstep(0.5, 0.6, a + (s - 0.5) * 0.25); c = mix(c, mix(lit, lit * 0.78, step(0.55, t)), li * 0.85);
	float rd = abs(p.x - 6.0 * sin(p.y * 0.08) - 3.0 * sin(p.y * 0.031 + 2.0));
	float m = smoothstep(1.7, 0.9, rd + (s - 0.5) * 1.2); c = mix(c, dirt * (0.88 + 0.3 * s), m * 0.85);
	if (m > 0.5 && t > 0.72) c = mix(c, vec3(0.56, 0.55, 0.52), 0.7);
	c = mix(c, c * 0.8, step(0.83, ns(vec3(p * 2.6, 9.0))) * 0.6);
	f_col = c * 0.97;
	ALBEDO = vec3(1.0);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float L = 0.27 + 0.13 * wn.y + 0.6 * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
		DIFFUSE_LIGHT = to_lin(ramp(f_col, L, bayer(FRAGCOORD.xy)));
	}
}
