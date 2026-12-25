shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 新版次元斬的地面範圍：蓄力時地面變暗、往外擴散，邊緣一圈細邊。UV.y 是離中心多遠
uniform float u = 0.0;              // 掃到哪裡，1 是整個範圍
uniform float lit = 0.0;            // 蓄滿那一下特別亮
uniform float full = 0.0;           // 蓄滿了是 1
uniform float fade = 1.0;
uniform float reach = 15.0;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v *= 1.0 - min(0.9, length(v) * 0.07) / length(v);      // 往鏡頭靠一點，草才不會整片蓋住
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	vec3 silver = vec3(0.80, 0.86, 0.95), c = vec3(0.010, 0.013, 0.034);
	float r = UV.y, a = 0.0;
	if (r < u) a = 0.26 + 0.40 * pow(smoothstep(u - 0.40, u, r), 2.0);      // 掃過的地面變暗，越靠近前緣越暗
	float rim = 1.0 - smoothstep(0.0, 0.07 / reach + fwidth(r) * 1.3, abs(r - u));
	float light = rim * (0.55 + 0.20 * full + 0.9 * lit) + exp(-abs(r - u) * reach * 0.8) * lit * 0.6 + step(r, u) * lit * lit * 0.16;      // 一圈很淡的細邊，蓄滿時閃一下
	light = clamp(light, 0.0, 1.0);
	c = mix(c, mix(silver, vec3(1.0), light), light);
	ALBEDO = c;
	ALPHA = clamp(max(a, light * 0.95), 0.0, 1.0) * fade;
}
