shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "common.gdshaderinc"
// 草叢：隨風擺動，法線一律朝上
varying float v_h;
varying vec3 f_col;

void vertex() {
	v_h = VERTEX.y / 0.4;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = VERTEX.y * 0.16 * sin(TIME * 1.7 + w.x * 0.6 + w.z * 0.4);
	VERTEX.x += s; VERTEX.z += s * 0.5;
	NORMAL = vec3(0.1, 1.0, 0.1);
}

void fragment() { f_col = COLOR.rgb * (0.7 + 0.55 * v_h); ALBEDO = vec3(1.0); }

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float L = 0.27 + 0.13 + 0.6 * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
		DIFFUSE_LIGHT = to_lin(ramp(f_col, L, bayer(FRAGCOORD.xy)));
	}
}
