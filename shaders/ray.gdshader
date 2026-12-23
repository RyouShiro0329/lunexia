shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, blend_add, fog_disabled;
#include "common.gdshaderinc"
// 從天井落下的光束
uniform vec3 col = vec3(0.55, 0.78, 0.95);
varying vec3 w_pos;
void vertex() { w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float s = ns(vec3(floor(UV.x * 26.0) * 0.6, floor(w_pos.y * 3.0) * 0.02 + TIME * 0.12, 1.0));
	float a = (1.0 - x * x) * smoothstep(1.0, 0.55, UV.y) * smoothstep(0.0, 0.05, UV.y) * (0.35 + 0.65 * s);
	ALBEDO = col * a * 0.20;
}
