shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 新版次元斬沒蓄滿時的拔刀斬：一整片順著地形的彎月，由左往右掃過去。UV.x 左到右、UV.y 內到外
uniform float age = 9.0;
uniform sampler2D grain : filter_linear, repeat_enable;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v *= 1.0 - min(0.6, length(v) * 0.08) / length(v);      // 往鏡頭靠一點，不被草擋住
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	float u = UV.x, run = smoothstep(0.0, 1.0, clamp(age / 0.13, 0.0, 1.0)) * 1.02;
	if (u > run) discard;                                   // 刀尖走到哪裡，刀光就只到哪裡
	float tip = pow(max(0.0, 1.0 - pow(abs(u * 2.0 - 1.0), 2.6)), 0.8);
	float s = (UV.y - 1.0 + tip) / max(0.02, tip);          // 兩頭收成尖
	if (s < 0.0) discard;
	float n = texture(grain, vec2(u * 0.55 + 0.1, UV.y * 0.9)).r * 0.6 + texture(grain, vec2(u * 1.3, UV.y * 2.1 + 0.3)).r * 0.4;
	float late = max(0.0, age - u * 0.13);                  // 先掃過的先散
	float die = smoothstep(0.12, 0.60, late);
	float head = exp(-(run - u) * 9.0) * step(age, 0.20);   // 刀尖最亮
	float edge = smoothstep(0.93, 0.985, s) * (1.0 - smoothstep(0.985, 1.0, s));
	float d = pow(s, 1.7) * (0.22 + 1.05 * n) + edge * 0.9 + head * 0.35 * s - die * (1.2 + 1.4 * (1.0 - n));
	d += (smoothstep(0.12, 0.42, s) - smoothstep(0.42, 0.50, s)) * (0.35 + 0.9 * n) * (1.0 - die);      // 裡面再一層刃，掃過敵人的高度
	float line = edge * (1.0 - smoothstep(0.30, 0.62, late));      // 外緣那條刃線留得最久
	float a = max(smoothstep(0.05, 0.55, d) * 0.92, line);
	vec3 c = mix(vec3(0.50, 0.58, 0.74), vec3(0.80, 0.86, 0.95), smoothstep(0.05, 0.4, d));
	ALBEDO = mix(c, vec3(1.0), max(smoothstep(0.45, 0.9, d), line));
	ALPHA = a * smoothstep(0.8, 2.6, -VERTEX.z);
}
