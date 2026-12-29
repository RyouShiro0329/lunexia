shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
// 2D 怪物立在 3D 場景裡：斜俯視時一格圖剛好對一格畫面；深度照「直立的人」算，才會正確地被樹擋住、站在草的前後。
uniform sampler2D tex : filter_nearest, repeat_disable;
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0);      // 這一格在圖上的位置與大小
uniform vec2 off = vec2(0.0);      // 左上角離腳底幾格，往下是正
uniform float hit = 0.0;
uniform vec2 bend = vec2(0.0);     // 被打彎：頭往旁邊歪多少、整隻壓扁多少
uniform float tall = 46.0;         // 身高幾格
uniform float blood = 0.0;
uniform float flag = 0.0;          // 外框：1 紅（擋不住）、-1 金（擋得住）
uniform float fade = 0.0;
uniform float gain = 1.18;
global uniform vec4 top;
varying vec2 at;
const float M = 1.0 / 27.0;
void vertex() {
	float foot = clamp(0.0, off.y, off.y + box.w);
	float y = UV.y < 0.25 ? off.y : UV.y < 0.75 ? foot : off.y + box.w;
	float pad = bend == vec2(0.0) ? 0.0 : ceil(abs(bend.x) * tall * 1.6) + 1.0;      // 歪出去的部分要有地方畫
	float x = off.x - pad + UV.x * (box.z + pad * 2.0);
	at = box.xy + vec2(x - off.x, y - off.y);
	vec3 p = MODEL_MATRIX[3].xyz, r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz, b = INV_VIEW_MATRIX[2].xyz;
	if (top.w > 0.5) {
		vec2 g = vec2(dot(p - INV_VIEW_MATRIX[3].xyz, r), dot(p - INV_VIEW_MATRIX[3].xyz, u)) / M;
		vec2 odd = mod(VIEWPORT_SIZE, 2.0) * 0.5;
		p += (r * (floor(g.x) + odd.x - g.x) + u * (floor(g.y) + odd.y - g.y)) * M;
		p += r * x * M - u * y * M + b * (0.3 + (y < 0.0 ? -y * 0.839 : y * 1.192) * M);
	} else {
		p += r * x * M + vec3(0.0, 1.0, 0.0) * -y * M * 1.12 + b * 0.15;
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
vec4 px(ivec2 q) {
	return q.x < int(box.x) || q.y < int(box.y) || q.x >= int(box.x + box.z) || q.y >= int(box.y + box.w) ? vec4(0.0) : texelFetch(tex, q, 0);
}
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	ivec2 q = ivec2(floor(at));
	float up = box.y - off.y - at.y;      // 離腳底幾格
	if (up > 0.0 && bend != vec2(0.0)) {
		up /= 1.0 - bend.y;
		q = ivec2(q.x - int(round(bend.x * tall * pow(min(up / tall, 1.35), 1.6))), int(floor(box.y - off.y - up)));
	}
	vec4 c = px(q);
	if (c.a < 0.12) discard;
	vec2 l = vec2(q) - box.xy;
	if (c.a < 0.9 && mod(l.x + l.y, 2.0) > 0.5) discard;      // 揮武器的殘影是半透明的，用網點畫
	float n = h2(floor(l / 3.0) + 7.0) * 0.6 + h2(l) * 0.4;
	float g = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	c.rgb = mix(c.rgb, vec3(0.16 + g * 0.72, 0.035 + g * 0.12, 0.035 + g * 0.10), step(1.0 - blood * 0.5, n) * 0.85);
	c.rgb *= gain;
	if (flag != 0.0) {
		float a = min(min(px(q + ivec2(1, 0)).a, px(q - ivec2(1, 0)).a), min(px(q + ivec2(0, 1)).a, px(q - ivec2(0, 1)).a));
		if (a < 0.12) c.rgb = flag > 0.0 ? vec3(0.95, 0.20, 0.14) : vec3(1.0, 0.80, 0.34);
	}
	if (hit > 0.0) {
		float a = min(min(px(q + ivec2(1, 0)).a, px(q - ivec2(1, 0)).a), min(px(q + ivec2(0, 1)).a, px(q - ivec2(0, 1)).a));
		c.rgb = mix(c.rgb, a < 0.12 ? vec3(0.05, 0.03, 0.04) : vec3(1.0, 0.97, 0.90), hit);      // 外框留著，白的才有形狀
	}
	if (fade > 0.0 && h2(l + 3.0) < fade) discard;
	ALBEDO = c.rgb;
}
