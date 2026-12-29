shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
// 主角的精細小圖立在場景裡，擺法和 haunt.gdshader 相同；圖裡存色號，顏色查 ink。
uniform sampler2D tex : filter_nearest, repeat_disable;
uniform sampler2D ink : filter_nearest, repeat_disable;
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0);      // 這一格在圖上的位置與大小
uniform vec2 off = vec2(0.0);      // 左上角離腳底幾格，往下是正
uniform float fine = 54.0;         // 每公尺幾格
uniform float hit = 0.0;
uniform float gain = 1.12;
global uniform vec4 top;
varying vec2 at;
void vertex() {
	float M = 1.0 / fine;
	float foot = clamp(0.0, off.y, off.y + box.w);
	float y = UV.y < 0.25 ? off.y : UV.y < 0.75 ? foot : off.y + box.w;
	float x = off.x + UV.x * box.z;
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
int px(ivec2 q) {
	return q.x < int(box.x) || q.y < int(box.y) || q.x >= int(box.x + box.z) || q.y >= int(box.y + box.w) ? 0 : int(texelFetch(tex, q, 0).r * 255.0 + 0.5);
}
void fragment() {
	int n = px(ivec2(floor(at)));
	if (n == 0) discard;
	vec3 c = texelFetch(ink, ivec2(n, 0), 0).rgb;
	ALBEDO = mix(c * gain, n == 1 ? c : vec3(1.0, 0.97, 0.90), hit);      // 1 號是外框，閃白的時候留著
}
