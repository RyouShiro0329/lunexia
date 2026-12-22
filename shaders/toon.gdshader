shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
// 物件主著色器。頂點色＝色票×環境遮蔽；UV.x＝零件編號，UV.y＝材質種類
global uniform vec3 player_pos;
uniform float hit = 0.0;
uniform bool fade = false;
varying vec3 v_local;
varying vec3 v_lnorm;
varying vec3 v_world;
varying vec3 f_col;
varying float f_kind;

void vertex() {
	v_local = VERTEX; v_lnorm = NORMAL;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool main_pass = PROJECTION_MATRIX[3][3] == 0.0;
	if (fade && main_pass && fade_cut(v_world, CAMERA_POSITION_WORLD, player_pos, bayer(FRAGCOORD.xy))) discard;
	vec3 a = abs(v_lnorm), c = COLOR.rgb, vL = v_local;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 uv = a.x > a.y && a.x > a.z ? vL.zy : a.y > a.z ? vL.xz : vL.xy;
	float k = UV.y, id = UV.x, g = ns(vL * 2.6 + id), g2 = ns(vL * 9.0 + 3.0);
	f_kind = k;
	if (!(k > 2.5 && k < 3.5)) {
		c *= 0.84 + 0.3 * g;
		if (k > 11.5) { c *= fract(uv.x / 0.075) < 0.2 ? 0.7 : 1.0; c *= 0.9 + 0.2 * g2; }
		else if (k > 10.5) { c *= 0.76 + 0.5 * ns(vec3(vL.x * 14.0, vL.y * 14.0, vL.z * 2.5) + id); }
		else if (k > 9.5) { c *= 0.9 + 0.16 * step(0.5, ns(vL * vec3(1.6, 4.0, 1.6) + id)); c *= 1.0 - 0.22 * step(0.8, ns(vL * 6.0));
			float m = smoothstep(0.35, 0.7, wn.y) * step(0.4, ns(v_world * 1.3)); c = mix(c, vec3(0.36, 0.45, 0.22) * (0.85 + 0.3 * g2), m * 0.9); }
		else if (k > 8.5) { c *= 0.72 + 0.56 * ns(vec3(vL.x * 9.0, vL.y * 1.3, vL.z * 9.0) + id); }
		else if (k > 7.5) { float f = ns(vL * vec3(6.0, 11.0, 6.0) + id); c *= 0.86 + 0.26 * step(0.5, f); c = mix(c, c * vec3(1.3, 1.22, 0.8), step(0.74, ns(vL * vec3(9.0, 14.0, 9.0) + 2.0))); }
		else if (k > 5.5 && k < 6.5) { c *= 0.86 + 0.28 * step(0.5, fract(uv.x * 2.2 + g * 0.8)); }
		else if (k > 4.5 && k < 5.5) { c *= 0.8 + 0.4 * ns(vec3(uv.x * 1.5, uv.y * 11.0, id)); c *= 1.0 - 0.3 * step(0.76, g2); }
		else if (k > 1.5 && k < 2.5) { c *= 0.82 + 0.36 * step(0.5, fract(vL.y * 1.5 + vL.z * 1.5)); c += 0.12 * step(0.78, g2); }
	}
	f_col = c;
	ALBEDO = vec3(1.0);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float by = bayer(FRAGCOORD.xy);
		float L = 0.27 + 0.13 * wn.y + 0.6 * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
		vec3 c = f_kind > 2.5 && f_kind < 3.5 ? f_col * 1.15 : ramp(f_col, L, by);
		if (hit > 0.0 && hit > by * 0.9) c = mix(c, vec3(1.0, 0.96, 0.82), 0.85);
		DIFFUSE_LIGHT = to_lin(c);
	}
}
