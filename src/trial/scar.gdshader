shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// 次元斬砍在地面上的軌跡，起點就是空中那一刀的落點，所以起點不收尖。UV：x 沿著刀痕、y 橫向；寬度在這裡展開；UV2：x 出現時間、y 亂數
uniform float now = 0.0;
uniform float hush = 0.0;
uniform float fade = 1.0;           // 收招後慢慢消失
uniform sampler2D grain : filter_linear, repeat_enable;
varying float dist;

void vertex() {
	vec3 v = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, t = mat3(VIEW_MATRIX) * NORMAL;      // NORMAL 放的是刀痕的方向
	dist = length(v);
	vec3 side = normalize(cross(t, v) + vec3(1e-5));
	v += side * (UV.y * 2.0 - 1.0) * mix(0.09, 0.15, UV2.y) * mix(1.0, dist / 8.0, 0.8);      // 朝向鏡頭展開，低角度看也一樣粗
	VERTEX = v * (1.0 - min(0.8, dist * 0.2) / dist);      // 往鏡頭靠一點，短草才不會整條蓋掉
}

void fragment() {
	float age = now - UV2.x;
	if (age < 0.0 || UV.x > age / 0.06) discard;
	float n = texture(grain, vec2(UV.x * 0.9 + UV2.y * 7.0, UV2.y * 3.0)).r - 0.5;
	float tip = pow(max(0.0, 1.0 - pow(abs((0.45 + 0.55 * UV.x) * 2.0 - 1.0), 1.6)), 0.9);
	float y = abs(UV.y * 2.0 - 1.0 + n * 0.25);
	float hot = exp(-age * 8.0) + hush;
	float core = 1.0 - smoothstep(0.10 * tip, 0.26 * tip + 0.01, y);
	float glow = pow(max(0.0, 1.0 - y / max(tip, 0.03)), 2.0) * (0.35 + 0.8 * hot);
	float groove = (1.0 - smoothstep(0.30 * tip, 0.55 * tip + 0.01, y)) * 0.55;      // 翻開的土：細細的暗邊
	float light = clamp(core * 0.9 + glow, 0.0, 1.0) * fade;
	ALBEDO = mix(vec3(0.015, 0.018, 0.028), mix(vec3(0.80, 0.86, 0.95), vec3(1.0), clamp(hot + core * 0.4, 0.0, 1.0)), clamp(light * 1.4, 0.0, 1.0));
	ALPHA = clamp(max(light, groove * sqrt(fade)), 0.0, 1.0) * smoothstep(0.5, 1.6, dist);
}
