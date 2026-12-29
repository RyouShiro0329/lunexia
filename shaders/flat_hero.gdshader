shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
// 主角的 2D 畫法：FlatHero 先把 3D 角色畫進一張很小的圖，這裡把那張圖立在場景裡，擺法和 haunt.gdshader 相同。
uniform sampler2D tex : filter_nearest, repeat_disable;
uniform float side = 192.0;       // 圖的邊長（格）
uniform float fine = 27.0;        // 每公尺幾格
uniform float foot = 120.0;       // 腳底在圖上第幾列
uniform float tall = 1.12;        // 從上面看會變矮，立起來時拉回原本的身高
uniform float lean = 0.64;        // 腳底以下的部分躺在地上，往鏡頭伸出去
global uniform vec4 top;
varying vec2 at;
const float STEPS = 11.0;
void vertex() {
	float M = 1.0 / fine;
	float y = UV.y < 0.25 ? -foot : UV.y < 0.75 ? 0.0 : side - foot;
	float x = (UV.x - 0.5) * side;
	at = vec2(UV.x * side, y + foot);
	vec3 p = MODEL_MATRIX[3].xyz, r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz, b = INV_VIEW_MATRIX[2].xyz;
	if (top.w > 0.5) {
		vec2 g = vec2(dot(p - INV_VIEW_MATRIX[3].xyz, r), dot(p - INV_VIEW_MATRIX[3].xyz, u)) / M;
		vec2 odd = mod(VIEWPORT_SIZE, 2.0) * 0.5;
		p += (r * (floor(g.x) + odd.x - g.x) + u * (floor(g.y) + odd.y - g.y)) * M;
		p += r * x * M - u * y * M + b * (0.3 + (y < 0.0 ? -y * 0.839 : y * 1.192) * M);
	} else {
		vec3 near = normalize(vec3(b.x, 0.0, b.z));
		p += r * x * M + (y < 0.0 ? vec3(0.0, -y * M * tall, 0.0) : near * y * M / lean + vec3(0.0, 0.03, 0.0)) + near * 0.1;
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	if (top.w < 0.5 && y >= 0.0) {      // 腳邊的刀光和披風深度往眼睛靠近，才不會被起伏的地面切掉；畫面上的位置不變
		vec4 n = PROJECTION_MATRIX * vec4(VERTEX * (y > 0.0 ? 0.86 : 0.95), 1.0);
		POSITION.z = n.z / n.w * POSITION.w;
	}
}
vec4 px(ivec2 q) {
	return min(q.x, q.y) < 0 || max(q.x, q.y) >= int(side) ? vec4(0.0) : texelFetch(tex, q, 0);
}
void fragment() {
	ivec2 q = ivec2(floor(at));
	vec4 c = px(q);
	if (c.a < 0.12) {      // 武器和衣角沒有自己的外框，補一圈深色
		float a = max(max(px(q + ivec2(1, 0)).a, px(q - ivec2(1, 0)).a), max(px(q + ivec2(0, 1)).a, px(q - ivec2(0, 1)).a));
		if (a < 0.9) discard;
		vec3 n = max(max(px(q + ivec2(1, 0)).rgb, px(q - ivec2(1, 0)).rgb), max(px(q + ivec2(0, 1)).rgb, px(q - ivec2(0, 1)).rgb));
		if (max(n.r, max(n.g, n.b)) < 0.24) discard;      // 旁邊已經是外框，不要描兩層
		c.rgb = vec3(0.055, 0.04, 0.05);
	} else if (c.a < 0.98) {      // 刀光：半透明的地方用網點，顏色照原本的
		if (c.a < 0.9 && mod(float(q.x + q.y), 2.0) > c.a * 2.2) discard;
		c.rgb /= max(c.a, max(c.r, max(c.g, c.b)));      // 只除透明度的話藍色會先頂到最亮，刀光就變成青色
	} else {      // 怪物的圖只用少少幾階顏色、明暗分得很開；主角的貼圖柔，要拉開再分階
		float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		float d = floor(mix(l, smoothstep(0.02, 0.97, l), 0.75) * STEPS + 0.5) / STEPS;
		c.rgb = mix(vec3(d), c.rgb * d / max(l, 0.02), 1.2);
	}
	ALBEDO = c.rgb;
}
