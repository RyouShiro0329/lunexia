shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 斬擊甩過去的光。UV.x 沿著刀勢第幾弧度、UV.y 內緣 0 到外緣 1；UV2.x 散掉幾成、UV2.y 離兩端多遠（0 就是尖端）；COLOR 主色與濃淡
#include "moonlight.gdshaderinc"
uniform sampler2D grain : filter_linear, repeat_enable;
float g(float x, float y) { return texture(grain, vec2(x, y)).r; }

// 有刷痕的寬氣流：外緣燒白、往內轉成主色、再退成深色，散的時候一絲一絲斷開
vec4 flow(vec2 p, float old, float tip, vec3 col) {
	float wide = g(p.x * 0.012, p.y * 0.12);
	float n = wide * 0.6 + g(p.x * 0.026 + 0.37, p.y * 0.44 + 0.2) * 0.4;
	float k = pow(clamp(tip * (0.55 + 0.9 * wide), 0.0, 1.0), 0.6);      // 刷痕有長有短，尖端才會分岔
	float t = (p.y - 0.80) / max(k, 0.02) + 0.80;
	float d = pow(clamp(t / 0.86, 0.0, 1.0), 1.3) * (1.0 - smoothstep(0.86, 1.0, t)) * (0.34 + 1.06 * n);
	d -= old * (0.35 + 1.3 * (1.0 - n));
	float a = smoothstep(0.02, 0.52, d);
	vec3 c = mix(col * col, col, smoothstep(0.06, 0.50, d));
	c = mix(c, vec3(1.0), smoothstep(0.50, 0.92, d));
	return vec4(moonlit(col) ? moonlight(p.y, d, col.b) : c, a);
}

void fragment() {
	vec4 q = flow(UV, UV2.x, UV2.y, COLOR.rgb);
	q.a *= COLOR.a;
	ALBEDO = q.rgb * q.a;
	ALPHA = q.a * (moonlit(COLOR.rgb) ? 0.90 : 0.80) * COLOR.a;      // 低於 1 的部分會往上加亮，光才會「發光」
}
