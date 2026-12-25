shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 新版次元斬的地面範圍：蓄力時地面變暗、往外擴散，邊緣一圈細邊；收尾碎開時換成三道刀弧往外衝。UV.x 角度、UV.y 離中心多遠
uniform float u = 0.0;              // 掃到哪裡，1 是整個範圍
uniform float now = 0.0;
uniform float lit = 0.0;            // 蓄滿那一下、碎開那一下特別亮
uniform float full = 0.0;           // 蓄滿了是 1
uniform bool arcs = false;          // 收尾碎開時才有刀弧
uniform float fade = 1.0;
uniform float reach = 15.0;
uniform sampler2D grain : filter_linear, repeat_enable;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v *= 1.0 - min(0.9, length(v) * 0.07) / length(v);      // 往鏡頭靠一點，草才不會整片蓋住
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

// 一圈裡有 n 道刀弧，頭粗尾尖。回傳 0～1 的粗細
float blade(float turn, float n) {
	float k = fract(turn * n);
	return pow(k, 1.8) * smoothstep(1.0, 0.86, k);
}

// 掃到 at 的一圈刀弧：外緣是刃，裡面是刷痕。b 是這個角度的粗細，wide 是最粗幾公尺
float sweep(float r, float at, float b, float wide, float n) {
	float d = (at - r) * reach / (0.15 + wide * b);
	return step(0.0, d) * (1.0 - smoothstep(0.25, 1.0, d)) * smoothstep(0.0, 0.35, n * 1.5 - d * 0.75) * smoothstep(0.02, 0.35, b);
}

void fragment() {
	vec3 silver = vec3(0.80, 0.86, 0.95), c = vec3(0.010, 0.013, 0.034);
	float turn = UV.x, r = UV.y, a = 0.0, light = 0.0;
	if (r < u) a = 0.26 + 0.40 * pow(smoothstep(u - 0.40, u, r), 2.0);      // 掃過的地面變暗，越靠近前緣越暗
	float rim = 1.0 - smoothstep(0.0, 0.07 / reach + fwidth(r) * 1.3, abs(r - u));
	if (arcs) {
		float n = texture(grain, vec2(turn - now * 0.05, r * reach * 0.62)).r * 0.8 + texture(grain, vec2(turn * 3.0, r * reach * 1.5)).r * 0.2;
		float b = blade(turn + now * 0.10, 3.0);
		light = max(sweep(r, u, b, 1.6, n), rim * (0.6 + 0.4 * b));
		light = max(light, sweep(r, u * 0.60, blade(-turn + now * 0.07, 5.0), 0.5, n) * 0.7) * (1.0 + lit * 1.2);
	} else {
		light = rim * (0.55 + 0.20 * full + 0.9 * lit) + exp(-abs(r - u) * reach * 0.8) * lit * 0.6 + step(r, u) * lit * lit * 0.16;      // 一圈很淡的細邊，蓄滿時閃一下
	}
	light = clamp(light, 0.0, 1.0);
	c = mix(c, mix(silver, vec3(1.0), light), light);
	ALBEDO = c;
	ALPHA = clamp(max(a, light * 0.95), 0.0, 1.0) * fade;
}
