shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
// 斜俯視的氣氛：場景畫完之後，由深度算回每個像素在世界的哪裡，一次處理夜色、燈光、貼地的霧與描邊。
// 地圖和角色的材質都不用知道現在是晚上。
#include "res://shaders/common.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D noise_l : filter_linear, repeat_enable;
uniform vec4 lamps[14];            // 燈：xyz 位置、w 照多遠
uniform vec3 tints[14];            // 顏色，晃動已經乘進去了（TopMain 每格算一次，不用每個像素算）
uniform int count = 0;
uniform vec3 night = vec3(0.30, 0.36, 0.48);        // 沒有燈的地方剩多少光
uniform vec3 mist = vec3(0.32, 0.38, 0.42);         // 霧的顏色
uniform float thick = 0.6;         // 霧多濃
uniform float rich = 1.0;          // 燈多亮
uniform float line = 0.55;         // 描邊壓多暗
uniform float grey = 0.35;         // 夜裡顏色褪多少
uniform vec4 hero = vec4(0.0);     // 主角的位置；w 是霧從地面往上多高
// 斜俯視是正投影：世界位置 = 近端那一點（at）＋ 深度 × 固定的一段（deep），不用每個像素乘一次矩陣
varying vec3 at;
varying flat vec3 deep;
varying flat vec3 v;
varying flat float far;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
	mat4 inv = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX;
	at = (inv * vec4(VERTEX.xy, -1.0, 1.0)).xyz;
	deep = (inv * vec4(0.0, 0.0, 2.0, 0.0)).xyz;
	v = normalize(INV_VIEW_MATRIX[2].xyz);
	far = 2.0 / abs(PROJECTION_MATRIX[2][2]);
}
#define raw(UV_) textureLod(dep, UV_, 0.0).r
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float d = raw(SCREEN_UV);
	vec3 w = at + deep * d;
	vec3 c = textureLod(scr, SCREEN_UV, 0.0).rgb;
	// 描邊：旁邊那一格比自己遠很多，自己就是邊緣。深度越近數字越大
	float e = 0.0;
	e = d - min(min(raw(SCREEN_UV + vec2(px.x, 0.0)), raw(SCREEN_UV - vec2(px.x, 0.0))), min(raw(SCREEN_UV + vec2(0.0, px.y)), raw(SCREEN_UV - vec2(0.0, px.y))));
	e = max(0.0, e * far);
	e = smoothstep(0.55, 1.1, e);
	vec3 n = normalize(cross(dFdx(w), dFdy(w)));
	n *= sign(dot(n, v) + 1e-5);
	// 燈光：離燈越近越亮，背著燈的一面暗
	vec3 L = vec3(0.0), scatter = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec3 t = lamps[i].xyz - w;
		float l = dot(t, t), r = lamps[i].w;
		if (l > r * r * 2.56) continue;
		l = sqrt(l);
		float k = max(0.0, 1.0 - l / r); k = k * k * (1.0 + 1.6 * k);
		L += tints[i] * k * (0.42 + 0.58 * clamp(dot(n, t / max(l, 0.01)) * 1.4 + 0.25, 0.0, 1.0));
		float s = max(0.0, 1.0 - l / (r * 1.6));
		scatter += tints[i] * s * s;
	}
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	float lit = clamp(dot(L, vec3(0.5)) * rich, 0.0, 1.0);
	c = mix(c, vec3(g), grey * (1.0 - lit));
	c *= mix(1.0, 1.0 - line, e);
	vec3 t = night + L * rich;
	c *= t / (1.0 + 0.45 * max(0.0, max(t.r, t.g) - 0.95));      // 燈底下不要亮到死白
	// 貼地的霧：越高越淡，一團一團慢慢飄，主角身邊散開一點
	float up = max(0.0, w.y - hero.y);
	vec2 q = w.xz + v.xz * up * 0.6;
	float a = texture(noise_l, q / 38.0 + TIME * vec2(0.006, 0.003)).g, b = texture(noise_l, q.yx / 15.0 - TIME * vec2(0.010, 0.004)).b;
	float m = smoothstep(0.42, 0.86, a * 0.66 + b * 0.42);
	float away = smoothstep(2.0, 9.5, length(w.xz - hero.xz));
	m = clamp((m * 0.85 + 0.16) * thick * exp(-up / hero.w) * mix(0.35, 1.0, away), 0.0, 0.92);
	c = mix(c, mist + scatter * 0.26 * rich, m);
	ALBEDO = c;
}
