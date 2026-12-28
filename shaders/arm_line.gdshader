shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform, fog_disabled;
#include "res://shaders/air.gdshaderinc"
// 圖轉立體的武器的外框，粗細和顏色跟 skin_line 一樣。CUSTOM0 是往外推的方向
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float flag = 0.0;
uniform float near_fade = 0.0;
varying vec3 wp;
void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = length(p);
	p += normalize(mat3(MODELVIEW_MATRIX) * CUSTOM0.xyz + vec3(0.0, 0.0, 1e-5)) * (top.w > 0.5 ? 0.030 : clamp(z * 0.0011, 0.003, 0.02));
	wp = (INV_VIEW_MATRIX * vec4(p, 1.0)).xyz;
	VERTEX = p * (1.0 + 0.012 / z);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	if (near_fade > 0.0 && PROJECTION_MATRIX[3][3] == 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * bayer(FRAGCOORD.xy))) discard;
	vec3 t = texture(atlas, UV).rgb;
	vec4 f = air(wp, CAMERA_POSITION_WORLD);
	ALBEDO = mix(t * t * vec3(0.50, 0.40, 0.44) + vec3(0.02, 0.012, 0.02), f.rgb, f.a * 0.85);
}
