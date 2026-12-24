shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_test_disabled, fog_disabled;
#include "common.gdshaderinc"
// 打擊星芒（tex）與刀痕（slash）
uniform sampler2D tex : source_color, filter_nearest;
uniform bool slash = false;
uniform float u = 0.0;
uniform float cool = 0.0;          // 1＝不用原本的橘紅色，改用 tone
uniform vec3 tone = vec3(0.52, 0.55, 0.61);
void fragment() {
	if (slash) {
		vec2 q = UV * 2.0 - 1.0; q = (floor(q * vec2(40.0, 7.0)) + 0.5) / vec2(40.0, 7.0);
		float k = abs(q.x) + abs(q.y) / max(0.02, 1.0 - u);
		if (k > 1.0) discard;
		ALBEDO = k > 0.62 ? mix(to_lin(vec3(0.86, 0.16, 0.10)), tone, cool) : vec3(1.0, 0.98, 0.94);
	} else {
		vec4 t = texture(tex, UV);
		if (t.a < 0.5) discard;
		ALBEDO = mix(t.rgb, tone * 0.5 + 0.52 + t.b * 0.3, cool);
	}
}
