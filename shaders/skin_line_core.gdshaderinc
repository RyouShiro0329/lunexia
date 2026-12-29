#include "res://shaders/air.gdshaderinc"
#include "res://shaders/skin.gdshaderinc"
#include "res://shaders/dye.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float flag = 0.0;
uniform float near_fade = 0.0;
varying vec3 wp;
void vertex() {
	do_skin(VERTEX, NORMAL, CUSTOM1);
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = length(p);
	p += normalize(mat3(MODELVIEW_MATRIX) * NORMAL + vec3(0.0, 0.0, 1e-5)) * (top.w > 0.5 ? 0.034 : PROJECTION_MATRIX[3][3] > 0.5 ? 1.84 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) : clamp(z * 0.0011, 0.003, 0.02)) * CUSTOM0.w;
	wp = (INV_VIEW_MATRIX * vec4(p, 1.0)).xyz;
	VERTEX = PROJECTION_MATRIX[3][3] > 0.5 ? p - vec3(0.0, 0.0, 0.05) : p * (1.0 + 0.012 / z);      // 平行投影的外框描得粗，要退遠一點，才不會從毛裡一點一點冒出來
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	if (near_fade > 0.0 && PROJECTION_MATRIX[3][3] == 0.0 && -VERTEX.z < near_fade * (0.45 + 0.55 * bayer(FRAGCOORD.xy))) discard;
	vec4 t = texture(atlas, UV) * COLOR;
#ifdef DYE
	t.rgb = dye(t.rgb, UV);
#endif
	if (t.a < 0.5) discard;
	vec4 f = air(wp, CAMERA_POSITION_WORLD);
	ALBEDO = mix(t.rgb * t.rgb * vec3(0.50, 0.40, 0.44) + vec3(0.02, 0.012, 0.02), f.rgb, f.a * 0.85);
}
