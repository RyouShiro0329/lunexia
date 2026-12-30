shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "common.gdshaderinc"
global uniform float oil;
// 光暈：永遠面向鏡頭的像素圓暈，疊加在火把與結晶上
varying vec3 col;
varying float seed;
void vertex() {
	col = COLOR.rgb;
	seed = float(INSTANCE_ID) * 1.7;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz));
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xyz *= 1.0 - 0.35 / length(c.xyz);
	POSITION = PROJECTION_MATRIX * vec4(c.xyz + vec3(VERTEX.xy * s.x, 0.0), 1.0);
	col *= 0.86 + 0.14 * sin(TIME * 7.0 + seed) * step(col.b, col.r);
}
void fragment() {
	vec2 q = mix((floor(UV * 26.0) + 0.5) / 26.0, UV, oil) * 2.0 - 1.0;      // 厚塗的光暈沒有格子
	float d = clamp(1.0 - length(q), 0.0, 1.0);
	ALBEDO = col * (d * d * 0.55 + smoothstep(0.62, 0.9, d) * 0.25);
}
