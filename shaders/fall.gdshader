shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// 瀑布水簾
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float speed = 1.0;
uniform vec3 tint = vec3(1.0);
void fragment() {
	vec2 uv = vec2(UV.x * 1.6, floor(UV.y * 160.0) / 64.0 - TIME * speed);
	vec4 t = texture(tex, uv);
	float e = abs(UV.x * 2.0 - 1.0);
	if (t.a < 0.5 || e > 0.86 + 0.14 * t.g) discard;
	ALBEDO = t.rgb * tint * (0.85 + 0.35 * smoothstep(0.8, 1.0, UV.y));
}
