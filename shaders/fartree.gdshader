shader_type spatial;
render_mode specular_disabled, diffuse_lambert_wrap, cull_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/air.gdshaderinc"
// 遠處的樹：一棵一片，永遠正對鏡頭。COLOR.a 是第幾種（÷ 8），順序和 tsukika.py 的 KINDS 相同；顏色的算法和近處的樹一致
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_disable;
uniform float near = 40.0;             // 比這近的由完整的樹來畫
const vec2 SIZE[5] = vec2[](vec2(3.6, 16.5), vec2(2.4, 9.0), vec2(4.2, 15.0), vec2(5.2, 11.0), vec2(3.6, 11.0));
varying vec3 w_pos;
varying vec3 tint;
varying flat vec3 who;
void vertex() {
	int k = int(COLOR.a * 8.0 + 0.5);
	vec3 o = MODEL_MATRIX[3].xyz, v = CAMERA_POSITION_WORLD - o;
	vec3 r = normalize(vec3(v.z, 0.0, -v.x) + 1e-5);
	float s = length(MODEL_MATRIX[0].xyz), h = length(MODEL_MATRIX[1].xyz);
	w_pos = o + r * VERTEX.x * SIZE[k].x * s + vec3(0.0, VERTEX.y * SIZE[k].y * h - 0.3, 0.0);
	if (length(v.xz) < near) w_pos = o;
	tint = COLOR.rgb * mix(0.42, 1.05, VERTEX.y);
	who = vec3(h1(vec3(floor(o.xz * 8.0), 5.0)), step(0.46, h1(vec3(floor(o.xz * 8.0), 9.0))), float(k));
	UV = vec2((float(k) + clamp(VERTEX.x * 0.5 + 0.5, 0.01, 0.99)) / 5.0, 1.0 - VERTEX.y);
	NORMAL = normalize(vec3(0.0, 1.0, 0.0) + normalize(vec3(v.x, 0.0, v.z) + 1e-5) * 0.55);
	VERTEX = (VIEW_MATRIX * vec4(w_pos, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 dx = dFdx(UV) * vec2(480.0, 224.0), dy = dFdy(UV) * vec2(480.0, 224.0);
	float lv = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (t.a * (1.0 + lv * 0.40) < 0.5) discard;
	vec3 c;
	if (t.g > 0.55) c = who.z > 3.5 ? vec3(0.36, 0.44, 0.20) * (0.4 + t.r) : vec3(0.42, 0.28, 0.24) * (0.4 + t.r);
	else if (who.z > 3.5) c = bamboo(t.r, who.x);
	else if (who.z > 2.5) c = autumn(t.r, who.x * 0.7 + 0.24);
	else c = who.z > 1.5 && who.y > 0.5 ? autumn(t.r, who.x) : leaf(t.r, who.x);
	ALBEDO = c * tint;
	AIR(w_pos, 1.0)
}
