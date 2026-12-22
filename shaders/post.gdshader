shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, skip_vertex_transform, cull_disabled;
#include "common.gdshaderinc"
// 後製：描邊、霧、顏色分階。貼在鏡頭前的全螢幕面上
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D id_tex : filter_nearest, repeat_disable;
uniform vec3 fog_color = vec3(0.60, 0.72, 0.72);
uniform vec3 sky_color = vec3(0.74, 0.84, 0.86);
uniform float fog_far = 60.0;
uniform bool lines = true;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float lin_z(float d, vec2 uv, mat4 ip) {
	vec4 v = ip * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE, uv = SCREEN_UV;
	vec3 c = to_srgb(texture(screen_tex, uv).rgb);   // 讀回來的畫面是線性值，先轉回定案色彩再運算
	vec3 i = texture(id_tex, uv).rgb;
	float by = bayer(FRAGCOORD.xy), raw = texture(depth_tex, uv).r, z = lin_z(raw, uv, INV_PROJECTION_MATRIX);
	if (lines) {
		float dk = 0.0, in1 = 0.0, hi = 0.0; bool red = false;
		// 畫面座標 y 向下，所以 (0,-1) 是上方
		const vec2 D[4] = vec2[](vec2(0.0, -1.0), vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(-1.0, 0.0));
		for (int k = 0; k < 4; k++) {
			vec2 q = clamp(uv + D[k] * px, px * 0.5, 1.0 - px * 0.5);
			vec3 j = texture(id_tex, q).rgb; float y = lin_z(texture(depth_tex, q).r, q, INV_PROJECTION_MATRIX);
			if (abs(j.r - i.r) > 0.002) { if (y < z) { dk = 1.0; if (j.b > 0.9 && i.b < 0.9) red = true; } else if (k == 0) hi = 1.0; }
			else if (i.r > 0.002) {
				if (abs(j.g - i.g) > 0.002) { if (z - y > 0.014 * z + 0.02) in1 = max(in1, 0.8); else if (k == 2 || k == 1) in1 = max(in1, 0.42); else if (k == 0) hi = max(hi, 0.8); }
				else if (z - y > 0.04 * z + 0.03) in1 = max(in1, 0.7);
			}
		}
		if (dk > 0.0) c = red ? vec3(0.86, 0.12, 0.10) : mix(c * 0.2, vec3(0.15, 0.115, 0.09), 0.75);
		else if (in1 > 0.0) c = mix(c, c * vec3(0.34, 0.30, 0.32), in1);
		else if (hi > 0.0) c = c * (1.0 + 0.22 * hi) + 0.03 * hi;
	}
	if (raw >= 0.99999) { float y = floor((1.0 - uv.y) * 9.0 + by) / 9.0; c = mix(fog_color, sky_color, clamp(y * 1.5 - 0.5, 0.0, 1.0)); }
	else { float f = clamp((z - fog_far * 0.22) / (fog_far * 0.78), 0.0, 1.0); f = floor(f * 7.0 + by) / 7.0; c = mix(c, fog_color, f * 0.92); }
	c = floor(clamp(c, 0.0, 1.0) * 20.0 + 0.5 + (by - 0.5) * 0.5) / 20.0;
	ALBEDO = to_lin(clamp(c, 0.0, 1.0));
}
