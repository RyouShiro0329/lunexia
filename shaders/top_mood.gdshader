shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
// 斜俯視的氣氛：場景畫完之後，由深度算回每個像素在世界的哪裡，一次處理夜色、燈光、貼地的霧與描邊。
// 畫面只有約 25 萬個像素，所以這一層很便宜；地圖和角色的材質都不用知道現在是晚上。
#include "res://shaders/common.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D noise_l : filter_linear, repeat_enable;
uniform vec4 lamps[14];            // 燈：xyz 位置、w 照多遠
uniform vec4 tints[14];            // rgb 顏色、a 晃動多少（火 1、燈籠 0.3）
uniform int count = 0;
uniform vec3 night = vec3(0.30, 0.36, 0.48);        // 沒有燈的地方剩多少光
uniform vec3 mist = vec3(0.32, 0.38, 0.42);         // 霧的顏色
uniform float thick = 0.6;         // 霧多濃
uniform float rich = 1.0;          // 燈多亮
uniform float line = 0.55;         // 描邊壓多暗
uniform float grey = 0.35;         // 夜裡顏色褪多少
uniform vec4 hero = vec4(0.0);     // 主角的位置；w 是霧從地面往上多高
varying mat4 inv;
varying float far;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
	inv = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX;
	far = 2.0 / abs(PROJECTION_MATRIX[2][2]);
}
#define raw(UV_) textureLod(dep, UV_, 0.0).r
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float d = raw(SCREEN_UV);
	vec4 h = inv * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
	vec3 w = h.xyz / h.w;
	vec3 c = textureLod(scr, SCREEN_UV, 0.0).rgb;
	// 描邊：旁邊那一格比自己遠很多，自己就是邊緣。深度越近數字越大
	float e = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 o = i == 0 ? vec2(1.0, 0.0) : i == 1 ? vec2(-1.0, 0.0) : i == 2 ? vec2(0.0, 1.0) : vec2(0.0, -1.0);
		e = max(e, (d - raw(SCREEN_UV + o * px)) * far);
	}
	e = smoothstep(0.55, 1.1, e);
	vec3 n = normalize(cross(dFdx(w), dFdy(w)));
	vec3 v = normalize(INV_VIEW_MATRIX[2].xyz);
	n *= sign(dot(n, v) + 1e-5);
	// 燈光：離燈越近越亮，背著燈的一面暗
	vec3 L = vec3(0.0), scatter = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec3 t = lamps[i].xyz - w;
		float l = length(t), r = lamps[i].w;
		if (l > r * 1.6) continue;
		float fl = 1.0 - tints[i].a * 0.16 * (0.5 + 0.5 * sin(TIME * 9.0 + float(i) * 5.0) * sin(TIME * 5.3 + float(i)));
		float k = max(0.0, 1.0 - l / r); k = k * k * (1.0 + 1.6 * k);
		L += tints[i].rgb * k * fl * (0.42 + 0.58 * clamp(dot(n, t / max(l, 0.01)) * 1.4 + 0.25, 0.0, 1.0));
		float s = max(0.0, 1.0 - l / (r * 1.6));
		scatter += tints[i].rgb * s * s * fl;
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
