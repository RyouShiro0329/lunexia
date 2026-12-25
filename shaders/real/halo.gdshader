shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// 光暈（寫實）：柔和的圓暈
varying vec3 col;
varying float seed;
void vertex() {
	col = COLOR.rgb;
	seed = float(INSTANCE_ID) * 1.7;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz)) * 1.25;
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xyz *= 1.0 - 0.35 / length(c.xyz);
	POSITION = PROJECTION_MATRIX * vec4(c.xyz + vec3(VERTEX.xy * s.x, 0.0), 1.0);
	col = col * col * (0.9 + 0.1 * sin(TIME * 7.0 + seed) * step(col.b, col.r));
}
void fragment() {
	float d = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = col * (d * d * 0.16 + pow(d, 6.0) * 0.35);
}
